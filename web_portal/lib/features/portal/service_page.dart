import 'package:flutter/material.dart';
import 'dart:html' as html;   // Hanya untuk web

class ServicePage extends StatefulWidget {
  final String title;
  final String content;   // full HTML dari Kong

  const ServicePage({
    super.key,
    required this.title,
    required this.content,
  });

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  late final html.IFrameElement _iframe;

  @override
  void initState() {
    super.initState();

    _iframe = html.IFrameElement()
      ..srcdoc = widget.content
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100vh';   // atau '100%'
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: HtmlElementView.fromTagName(          // ← Ganti ke .fromTagName
        key: UniqueKey(),                         // penting agar tidak reuse
        tagName: 'div',                           // kita buat <div> kosong
        onElementCreated: (element) {
          // element ini adalah <div> yang dibuat Flutter
          final div = element as html.DivElement;
          div.append(_iframe);                    // masukkan iframe ke dalam div
        },
      ),
    );
  }
}