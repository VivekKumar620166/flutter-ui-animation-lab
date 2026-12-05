// isolates_compute_demo.dart
//
// Demonstrates offloading heavy JSON parsing to a background isolate so the
// main thread (and therefore the UI) never stalls.
//
// Why isolates matter here:
//   Dart is single-threaded per isolate.  Parsing megabytes of JSON on the
//   main isolate blocks the event loop, causing frame drops (jank).  Sending
//   the raw string to a background isolate lets the main isolate keep rendering
//   at 60/120 fps while the CPU-intensive work runs in parallel.
//
// Flutter 3.7+ exposes Isolate.run() which is the cleanest API for
// fire-and-forget background work.  compute() (from flutter/foundation.dart)
// is an older but still widely used alternative that wraps the same mechanism.

import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart'; // compute()
import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Data model
// ---------------------------------------------------------------------------

class Product {
  final int id;
  final String name;
  final double price;
  final String category;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      category: json['category'] as String,
    );
  }
}

// ---------------------------------------------------------------------------
// Heavy parsing helpers (called in background isolate)
// ---------------------------------------------------------------------------

/// Simulates a large JSON payload (~5 000 product objects).
///
/// In production this would come from an HTTP response body or a local file.
/// We generate it here so the demo is self-contained.
String buildLargeJsonPayload() {
  final buffer = StringBuffer('[');
  for (int i = 0; i < 5000; i++) {
    if (i > 0) buffer.write(',');
    buffer.write('{'
        '"id":$i,'
        '"name":"Product $i",'
        '"price":${(i * 1.99).toStringAsFixed(2)},'
        '"category":"${i.isEven ? 'Electronics' : 'Clothing'}"'
        '}');
  }
  buffer.write(']');
  return buffer.toString();
}

/// Pure function: decodes JSON and maps it to a list of [Product] objects.
///
/// Must be a top-level or static function because Isolate.run() / compute()
/// require the entry-point to be sendable across isolate boundaries.
List<Product> _parseProductsJson(String jsonString) {
  // jsonDecode is itself O(n) on the string length, then the mapping loop
  // is another O(n).  Together they can easily take 100-300 ms on a mid-range
  // device for a 1 MB payload — plenty of jank on the main thread.
  final List<dynamic> raw = jsonDecode(jsonString) as List<dynamic>;
  return raw
      .map((e) => Product.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

// ---------------------------------------------------------------------------
// Approach 1 — Isolate.run()  (Flutter 3.7+ / Dart 2.19+)
// ---------------------------------------------------------------------------
//
// Isolate.run() spawns a fresh isolate, runs the callback, returns the result,
// then tears the isolate down automatically.  It is the recommended approach
// for one-shot background work because it has no setup boilerplate.

Future<List<Product>> parseWithIsolateRun(String jsonString) async {
  // The closure captures `jsonString`.  Dart copies the string into the new
  // isolate's heap because strings are transferable (they satisfy
  // SendPort.send() requirements).
  return Isolate.run(() => _parseProductsJson(jsonString));
}

// ---------------------------------------------------------------------------
// Approach 2 — compute()  (available since early Flutter; works everywhere)
// ---------------------------------------------------------------------------
//
// compute() is a thin Flutter wrapper around Isolate.spawn().  It accepts a
// top-level/static function and a single argument.  Prefer Isolate.run() in
// new code, but compute() is fine and more familiar in existing codebases.

Future<List<Product>> parseWithCompute(String jsonString) async {
  return compute(_parseProductsJson, jsonString);
}

// ---------------------------------------------------------------------------
// UI
// ---------------------------------------------------------------------------

void main() => runApp(const IsolatesComputeDemoApp());

class IsolatesComputeDemoApp extends StatelessWidget {
  const IsolatesComputeDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Isolates & Compute Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const IsolatesDemoPage(),
    );
  }
}

class IsolatesDemoPage extends StatefulWidget {
  const IsolatesDemoPage({super.key});

  @override
  State<IsolatesDemoPage> createState() => _IsolatesDemoPageState();
}

class _IsolatesDemoPageState extends State<IsolatesDemoPage> {
  // Parsing state
  bool _isLoading = false;
  String _statusMessage = 'Press a button to start parsing.';
  int _parsedCount = 0;
  Duration? _elapsed;

  // Which approach was last used
  String _approach = '';

  Future<void> _runParse({required bool useIsolateRun}) async {
    setState(() {
      _isLoading = true;
      _approach = useIsolateRun ? 'Isolate.run()' : 'compute()';
      _statusMessage = 'Generating JSON payload…';
      _parsedCount = 0;
      _elapsed = null;
    });

    // Build the payload on the main thread first (fast string concatenation).
    // In a real app this would be an http.Response.body string.
    final payload = buildLargeJsonPayload();

    setState(() => _statusMessage = 'Parsing in background isolate…');

    final stopwatch = Stopwatch()..start();

    try {
      final products = useIsolateRun
          ? await parseWithIsolateRun(payload)
          : await parseWithCompute(payload);

      stopwatch.stop();

      setState(() {
        _parsedCount = products.length;
        _elapsed = stopwatch.elapsed;
        _statusMessage = 'Done via $_approach';
        _isLoading = false;
      });
    } catch (e) {
      stopwatch.stop();
      setState(() {
        _statusMessage = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Background Isolate / compute()'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---- Explanation card ----
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'This demo parses a 5 000-item JSON array.\n'
                  'Without isolates that work would block the UI thread.\n'
                  'Both buttons offload the parsing to a background isolate.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),

            const SizedBox(height: 32),

            // ---- Buttons ----
            FilledButton.icon(
              onPressed:
                  _isLoading ? null : () => _runParse(useIsolateRun: true),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Parse with Isolate.run()'),
            ),

            const SizedBox(height: 12),

            FilledButton.tonalIcon(
              onPressed:
                  _isLoading ? null : () => _runParse(useIsolateRun: false),
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('Parse with compute()'),
            ),

            const SizedBox(height: 40),

            // ---- Status / result ----
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else ...[
              Text(
                _statusMessage,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (_parsedCount > 0) ...[
                const SizedBox(height: 16),
                _ResultTile(
                  label: 'Products parsed',
                  value: _parsedCount.toString(),
                ),
                _ResultTile(
                  label: 'Time taken',
                  value: _elapsed != null
                      ? '${_elapsed!.inMilliseconds} ms'
                      : '—',
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  final String label;
  final String value;

  const _ResultTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
