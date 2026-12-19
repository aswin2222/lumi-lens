import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../ui.dart';
import 'gemma_response.dart';
import 'gemma_service.dart';
import 'gemma_status.dart';
import 'model_manager.dart';
import 'translation_service.dart';

/// Offline AI Setup, Performance Modes, Language Packs, Diagnostics & Readiness Check.
class OfflineAiScreen extends StatefulWidget {
  const OfflineAiScreen({
    super.key,
    required this.gemma,
    required this.translation,
    required this.targetLang,
    required this.hasOfflineVoice,
  });

  final GemmaService gemma;
  final OfflineTranslationService translation;
  final SupportedTranslationLang targetLang;
  final Future<bool> Function() hasOfflineVoice;

  @override
  State<OfflineAiScreen> createState() => _OfflineAiScreenState();
}

class _OfflineAiScreenState extends State<OfflineAiScreen> {
  final _promptCtrl = TextEditingController(
    text: 'Explain why the sky looks blue in two simple sentences.',
  );
  final _tokenCtrl = TextEditingController();

  bool _showTokenField = false;
  bool _runningDiag = false;
  bool _runningBench = false;
  bool _runningReadiness = false;
  bool? _isOnline;

  GemmaDiagnosticResult? _diagResult;
  OfflineReadinessReport? _readiness;
  final Map<SupportedTranslationLang, bool> _packStatus = {};
  SupportedTranslationLang? _downloadingPack;

  GemmaService get gemma => widget.gemma;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshAll());
  }

  Future<void> _refreshAll() async {
    await gemma.init();
    await _refreshConnectivity();
    await _refreshPacks();
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (!mounted) return;
      setState(() => _isOnline = !results.contains(ConnectivityResult.none));
    } catch (_) {}
  }

  Future<void> _refreshPacks() async {
    for (final lang in SupportedTranslationLang.values) {
      final ok = await widget.translation.isPackInstalled(lang);
      if (mounted) _packStatus[lang] = ok;
    }
    if (mounted) setState(() {});
  }

  Future<void> _downloadModel(GemmaModelId id) async {
    final spec = GemmaModelSpec.of(id);
    final mobile = await gemma.modelManager.isOnMobileData();
    if (mobile && mounted) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: paper,
          title: const Text('Download over mobile data?'),
          content: Text(
            '${spec.displayName} is ~${(spec.expectedSizeBytes / (1024 * 1024)).round()} MB. '
            'Wi-Fi is recommended.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Download')),
          ],
        ),
      );
      if (ok != true) return;
    }

    final ok = await gemma.modelManager.downloadModel(
      id,
      hfToken: _tokenCtrl.text.trim(),
    );
    if (!mounted) return;
    final err = gemma.modelManager.slot(id).errorMessage ?? '';
    if (!ok && (err.contains('401') || err.contains('403'))) {
      setState(() => _showTokenField = true);
    }
  }

  Future<void> _runDiagnostic() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty || _runningDiag) return;
    setState(() {
      _runningDiag = true;
      _diagResult = null;
    });
    await _refreshConnectivity();
    final res = await gemma.runDiagnosticTest(prompt);
    if (!mounted) return;
    setState(() {
      _runningDiag = false;
      _diagResult = res;
    });
  }

  Future<void> _runBenchmark() async {
    if (_runningBench) return;
    setState(() => _runningBench = true);
    await gemma.benchmarkBackends();
    if (!mounted) return;
    setState(() => _runningBench = false);
  }

  Future<void> _runReadinessCheck() async {
    if (_runningReadiness) return;
    setState(() => _runningReadiness = true);
    await _refreshConnectivity();
    final report = await gemma.runOfflineReadinessCheck(
      translation: widget.translation,
      targetLang: widget.targetLang,
      hasOfflineVoice: widget.hasOfflineVoice,
    );
    if (!mounted) return;
    setState(() {
      _runningReadiness = false;
      _readiness = report;
    });
  }

  String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        backgroundColor: paper,
        foregroundColor: colors.ink,
        elevation: 0,
        title: const Text('Offline AI & Diagnostics', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListenableBuilder(
        listenable: gemma,
        builder: (context, _) {
          final m = gemma.lastMetrics;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
            children: [
              _sectionHeader('Performance Mode'),
              _card(
                child: Column(
                  children: [
                    for (final mode in AiPerformanceMode.values)
                      RadioListTile<AiPerformanceMode>(
                        value: mode,
                        groupValue: gemma.performanceMode,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(mode.title, style: TextStyle(fontWeight: FontWeight.w700, color: colors.ink)),
                        subtitle: Text(mode.subtitle, style: const TextStyle(fontSize: 12, color: muted)),
                        onChanged: (v) {
                          if (v != null) unawaited(gemma.setPerformanceMode(v));
                        },
                      ),
                    const Divider(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Active: ${gemma.activeSpec.displayName}\n'
                            'Backend: ${gemma.activeBackend.label} • '
                            'Network: ${_isOnline == null ? "..." : (_isOnline! ? "Online" : "Offline")}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: muted),
                          ),
                        ),
                        if (!gemma.runtimeManager.isInitialized)
                          TextButton(
                            onPressed: gemma.runtimeManager.retryInitialization,
                            child: const Text('Retry Init'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionHeader('On-Device Models'),
              for (final slot in gemma.modelManager.allSlots) ...[
                _modelCard(slot),
                const SizedBox(height: 10),
              ],
              TextButton(
                onPressed: () => setState(() => _showTokenField = !_showTokenField),
                child: Text(
                  _showTokenField
                      ? 'Hide Hugging Face token'
                      : 'Hugging Face read token (for gated downloads)',
                ),
              ),
              if (_showTokenField)
                _card(
                  child: TextField(
                    controller: _tokenCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Hugging Face Token (hf_... — never saved)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              _sectionHeader('Offline Language Packs (ML Kit)'),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Independent of Gemma. Malayalam is not supported by google_mlkit_translation 1.0.3.',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    const SizedBox(height: 8),
                    for (final lang in SupportedTranslationLang.values)
                      if (lang != SupportedTranslationLang.en)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  lang.displayName,
                                  style: TextStyle(fontWeight: FontWeight.w600, color: colors.ink),
                                ),
                              ),
                              if (_downloadingPack == lang)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              else if (_packStatus[lang] == true) ...[
                                const Icon(Icons.check_circle_rounded, size: 18, color: deep),
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () async {
                                    await widget.translation.deletePack(lang);
                                    await _refreshPacks();
                                  },
                                  child: const Text('Remove'),
                                ),
                              ] else
                                OutlinedButton(
                                  onPressed: () async {
                                    setState(() => _downloadingPack = lang);
                                    await widget.translation.downloadPack(lang);
                                    if (mounted) setState(() => _downloadingPack = null);
                                    await _refreshPacks();
                                  },
                                  child: const Text('Download (~30 MB)'),
                                ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionHeader('Performance Diagnostics'),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Runtime init: ${gemma.runtimeManager.initDurationMs ?? "-"} ms\n'
                      'Model load: ${gemma.lastLoadDurationMs ?? "-"} ms\n'
                      'TTFT: ${gemma.lastTtftMs ?? "-"} ms  •  '
                      'Speed: ${gemma.lastTokensPerSec?.toStringAsFixed(1) ?? "-"} tok/s\n'
                      'Inference: ${gemma.lastInferenceDurationMs ?? "-"} ms  •  '
                      'Translation: ${widget.translation.lastTranslationDurationMs ?? "-"} ms\n'
                      'Process RAM (PSS): ${m.pssMb?.toStringAsFixed(1) ?? "-"} MB  •  '
                      'Avail RAM: ${m.availRamMb?.toStringAsFixed(0) ?? "-"} MB\n'
                      'Free storage: ${m.freeStorageMb?.toStringAsFixed(0) ?? "-"} MB  •  '
                      'Thermal: ${m.thermalLabel}',
                      style: const TextStyle(fontSize: 12.5, height: 1.45, color: muted),
                    ),
                    if (gemma.recentErrors.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Recent error: ${gemma.recentErrors.last}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: _promptCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Uncached live test prompt',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: BigButton(
                            _runningDiag ? 'Testing…' : 'Run Live Test',
                            icon: Icons.play_arrow_rounded,
                            onTap: _runningDiag ? null : _runDiagnostic,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: BigButton(
                            _runningBench ? 'Benchmarking…' : 'Benchmark Backends',
                            icon: Icons.speed_rounded,
                            quiet: true,
                            onTap: _runningBench ? null : _runBenchmark,
                          ),
                        ),
                      ],
                    ),
                    if (_diagResult != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          _diagResult!.success
                              ? '[${_diagResult!.backend.label}] ${_diagResult!.output}'
                              : 'FAIL: ${_diagResult!.error}',
                          style: TextStyle(
                            fontSize: 13,
                            color: _diagResult!.success ? colors.ink : const Color(0xFF991B1B),
                          ),
                        ),
                      ),
                    ],
                    if (gemma.lastBenchmarks.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      for (final b in gemma.lastBenchmarks)
                        Text(
                          '${b.backend.label}: ${b.supported ? "${b.tokensPerSec.toStringAsFixed(1)} tok/s (TTFT ${b.ttftMs} ms)" : "Unsupported (${b.error})"}',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionHeader('Offline Readiness Check'),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BigButton(
                      _runningReadiness ? 'Checking…' : 'Verify Offline Readiness',
                      icon: Icons.verified_user_rounded,
                      quiet: true,
                      onTap: _runningReadiness ? null : _runReadinessCheck,
                    ),
                    if (_readiness != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _readiness!.fullyOfflineReady
                            ? 'Fully Offline Ready'
                            : 'Missing items for full offline readiness:',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _readiness!.fullyOfflineReady ? deep : const Color(0xFF991B1B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _checkRow('AI runtime initialized', _readiness!.runtimeInitialized),
                      _checkRow('Model file installed & verified', _readiness!.modelInstalled),
                      _checkRow('Model opens cleanly', _readiness!.modelOpens),
                      _checkRow('Local inference passes', _readiness!.localInferencePasses),
                      _checkRow('Language pack installed', _readiness!.translationPackInstalled),
                      _checkRow('Telugu translation works', _readiness!.teluguTranslationWorks),
                      _checkRow('Offline TTS voice available', _readiness!.offlineVoiceAvailable),
                      if (_readiness!.missingItems.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          _readiness!.missingItems.join(' • '),
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _modelCard(ModelSlotState slot) {
    final spec = slot.spec;
    final isActive = gemma.activeModelId == spec.id;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${spec.displayName}${isActive ? " (Active)" : ""}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: colors.ink),
                ),
              ),
              _badge(slot.state.label),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${spec.architecture} • ${spec.quantization}\n'
            'Size: ${_mb(spec.expectedSizeBytes)} • '
            'Verified: ${slot.checksumVerified ? "SHA-256 OK" : "No"} • '
            'Runtime: ${slot.registeredInRuntime ? "Registered" : "Not registered"}',
            style: const TextStyle(fontSize: 12, height: 1.4, color: muted),
          ),
          if (slot.errorMessage != null) ...[
            const SizedBox(height: 6),
            Text(slot.errorMessage!, style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B))),
          ],
          if (slot.isBusy) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: slot.state == GemmaLifecycleState.verifying ||
                      slot.state == GemmaLifecycleState.registering
                  ? null
                  : slot.progress,
            ),
            const SizedBox(height: 6),
            Text(
              '${(slot.progress * 100).toStringAsFixed(1)}% (${_mb(slot.downloadedBytes)} / ${_mb(slot.totalBytes)})',
              style: const TextStyle(fontSize: 12, color: muted),
            ),
            TextButton(onPressed: gemma.modelManager.cancelOperation, child: const Text('Pause / Cancel')),
          ] else ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (slot.fileVerifiedOnDisk && !slot.registeredInRuntime)
                  FilledButton(
                    onPressed: () => gemma.modelManager.retryRegistration(spec.id),
                    child: const Text('Retry Registration'),
                  )
                else if (!slot.fileVerifiedOnDisk) ...[
                  FilledButton(
                    onPressed: () => _downloadModel(spec.id),
                    child: Text(
                      slot.state == GemmaLifecycleState.paused
                          ? 'Resume (${_mb(slot.downloadedBytes)})'
                          : 'Download',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => gemma.modelManager.importModelFile(spec.id),
                    child: const Text('Import .litertlm'),
                  ),
                ],
                if (slot.fileVerifiedOnDisk || slot.state == GemmaLifecycleState.paused)
                  TextButton(
                    onPressed: () => gemma.deleteModel(spec.id),
                    child: const Text('Delete'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _checkRow(String label, bool ok) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
                size: 16, color: ok ? deep : const Color(0xFF991B1B)),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      );

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: colors.ink)),
      );

  Widget _card({required Widget child}) => Material(
        color: soft,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: child,
        ),
      );

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: colors.ink)),
      );
}
