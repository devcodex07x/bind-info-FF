import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../core/tools.dart';
import '../widgets/glass.dart';
import 'result_view.dart';

/* ==========================================================================
   tool stage — port of tools.js: field prefill → validate → POST → carry
   response tokens into the next step → render the result
   ========================================================================== */

class ToolStage extends StatefulWidget {
  final ToolDef tool;

  const ToolStage({super.key, required this.tool});

  @override
  State<ToolStage> createState() => _ToolStageState();
}

class _ToolStageState extends State<ToolStage> {
  int _step = 0;
  final Map<String, dynamic> _data = <String, dynamic>{};
  final Map<int, Map<String, String>> _stepValues =
      <int, Map<String, String>>{};

  final Map<String, TextEditingController> _ctrl =
      <String, TextEditingController>{};
  final Map<String, String> _select = <String, String>{};
  final Map<String, bool> _check = <String, bool>{};
  final Set<String> _reveal = <String>{};

  bool _busy = false;
  String? _alertKind;
  String? _alertTitle;
  String? _alertMsg;

  Map<String, dynamic>? _result;
  bool _resultOk = false;
  int _resultMs = 0;

  ToolStep get _s => widget.tool.steps[_step];
  bool get _isInline => _s.action.inline != null;

  @override
  void initState() {
    super.initState();
    _initStep();
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  /* ------------------------------------------------------------- fields */

  String? _initialValue(FieldDef f) {
    final saved = _stepValues[_step];
    if (f.valueFrom != null &&
        _data[f.valueFrom] != null &&
        (saved == null || !saved.containsKey(f.name))) {
      return '${_data[f.valueFrom]}';
    }
    if (saved != null && saved.containsKey(f.name)) return saved[f.name];
    if (f.valueFrom == null && !f.noCarry && _data.containsKey(f.name)) {
      return '${_data[f.name]}';
    }
    return f.dflt;
  }

  void _initStep() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    _ctrl.clear();
    _select.clear();
    _check.clear();

    for (final f in _s.fields) {
      final v = _initialValue(f);
      if (f.type == 'checkbox') {
        _check[f.name] = v == '1' || v == 'true';
      } else if (f.type == 'select') {
        var value = v ?? '';
        if (value.isEmpty && f.options.isNotEmpty) value = f.options[0][0];
        _select[f.name] = value;
      } else {
        _ctrl[f.name] = TextEditingController(text: v ?? '');
      }
    }
  }

  Map<String, String> _collect() {
    final out = <String, String>{};
    final names = <String>{};

    for (final f in _s.fields) {
      if (f.type == 'checkbox') {
        out[f.name] = _check[f.name] == true ? '1' : '';
      } else if (f.type == 'select') {
        out[f.name] = _select[f.name] ?? '';
      } else {
        out[f.name] = (_ctrl[f.name]?.text ?? '').trim();
      }
      names.add(f.name);
    }

    // fields explicitly bound to a previous response
    for (final f in _s.fields) {
      if (f.valueFrom != null &&
          (out[f.name] ?? '').isEmpty &&
          _data[f.valueFrom] != null) {
        out[f.name] = '${_data[f.valueFrom]}';
      }
    }

    // everything downstream that this form does not collect
    for (final k in kCarryKeys) {
      if (!names.contains(k) && _data[k] != null) out[k] = '${_data[k]}';
    }
    return out;
  }

  String? _validate(Map<String, String> values) {
    for (final f in _s.fields) {
      final v = values[f.name] ?? '';
      if (f.type == 'checkbox') {
        if (f.required && v != '1') return 'Please confirm: ${f.label}';
        continue;
      }
      if (f.required && v.isEmpty) return '${f.label} is required.';
      if ((f.name == 'sec_code' || f.name == 'code') &&
          v.isNotEmpty &&
          !RegExp(r'^\d{6}$').hasMatch(v)) {
        return 'Security code must be exactly 6 digits.';
      }
    }
    return null;
  }

  /* --------------------------------------------------------------- run */

  void _setAlert(String kind, String title, String msg) {
    if (!mounted) return;
    setState(() {
      _alertKind = kind;
      _alertTitle = title;
      _alertMsg = msg;
    });
  }

  void _clearAlert() {
    _alertKind = null;
    _alertTitle = null;
    _alertMsg = null;
  }

  Future<void> _run() async {
    if (_busy) return;
    // capture the step we are acting on — _step may change after the await
    final step = _s;
    final values = _collect();
    final vErr = _validate(values);
    if (vErr != null) {
      _setAlert('err', 'Check the form', vErr);
      showToast(context, kind: 'err', title: 'Check the form', msg: vErr);
      return;
    }
    _stepValues[_step] = values;

    setState(() {
      _busy = true;
      _clearAlert();
    });

    // route the request from a copy of the state so a failed attempt never
    // corrupts what previous steps established
    final probe = <String, dynamic>{..._data, ...values};
    final api = step.action.api;
    String? path;
    if (api is ApiPathFn) {
      path = api(probe);
    } else if (api is String) {
      path = api;
    } else {
      path = null;
    }

    final ApiResult r;
    if (path == null) {
      r = ApiResult.local(values);
    } else {
      r = await App.api.post(path, body: values, tag: widget.tool.id);
    }

    if (!mounted) return;
    setState(() => _busy = false);

    if (!r.ok) {
      _setAlert('err', 'Request failed', r.error);
      showToast(context, kind: 'err', title: widget.tool.title, msg: r.error);
      if (r.body.containsKey('raw') || r.body.containsKey('data')) {
        setState(() {
          _result = r.body;
          _resultOk = false;
          _resultMs = r.ms;
        });
      }
      return;
    }

    // commit values + response tokens into the shared step state
    _data.addAll(values);
    for (final k in kCarryKeys) {
      final v = r.body[k];
      if (v != null && '$v'.isNotEmpty) _data[k] = v;
    }
    for (final k in const <String>[
      'verifier_token',
      'identity_token',
      'access_token',
    ]) {
      if (r.body[k] != null) _data[k] = r.body[k];
    }

    showToast(
      context,
      kind: 'ok',
      title: widget.tool.title,
      msg: '${step.action.label} · ${r.ms} ms',
    );

    if (step.finalStep) {
      setState(() {
        _result = r.body;
        _resultOk = true;
        _resultMs = r.ms;
      });
      return;
    }

    final NextResult nr =
        step.next != null ? step.next!(r.body) : NextResult.next(_step + 1);

    if (nr.step == null) {
      _setAlert(
        'info',
        nr.stopTitle ?? 'Stopped',
        nr.stopMsg ?? 'The flow stopped here.',
      );
      return;
    }

    setState(() {
      _step = nr.step!;
      _initStep();
    });

    if (step.next != null && r.body['summary'] != null) {
      _setAlert('ok', 'Loaded', '${r.body['summary']}');
    } else if (nr.okMsg != null) {
      _setAlert('ok', 'Done', nr.okMsg!);
    } else if (step.action.okMsg != null) {
      _setAlert('ok', 'Done', step.action.okMsg!);
    }
  }

  void _back() {
    _stepValues[_step] = _collect();
    setState(() {
      _step = _step > 0 ? _step - 1 : 0;
      _clearAlert();
      _initStep();
    });
  }

  /* -------------------------------------------------------------- build */

  @override
  Widget build(BuildContext context) {
    final t = widget.tool;
    final color = toneColor(t.tone);

    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          /* header --------------------------------------------- */
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Icon(t.icon, size: 22, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.desc,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (t.danger) ...<Widget>[
            const SizedBox(height: 12),
            _dangerBanner(),
          ],

          if (t.steps.length > 1) ...<Widget>[
            const SizedBox(height: 16),
            _stepper(color),
          ],

          if (_alertKind != null) ...<Widget>[
            const SizedBox(height: 14),
            _alertBox(),
          ],

          const SizedBox(height: 14),
          for (final f in _s.fields) ...<Widget>[
            _buildField(f, color),
            const SizedBox(height: 13),
          ],

          /* actions -------------------------------------------- */
          _actions(),
          const SizedBox(height: 10),
          Text(
            '${t.title} · step ${_step + 1}/${t.steps.length}',
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),

          if (_result != null) ...<Widget>[
            const SizedBox(height: 16),
            ToolResult(
              tool: t,
              data: _result!,
              ok: _resultOk,
              ms: _resultMs,
              onClear: () => setState(() => _result = null),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dangerBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.err.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.err.withOpacity(0.35)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.warning_amber_outlined, size: 17, color: AppColors.err),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'DANGER — irreversible. Double check the account before confirming.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ------------------------------------------------------------- stepper */

  Widget _stepper(Color color) {
    final steps = widget.tool.steps;
    return SizedBox(
      height: 32,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            for (var i = 0; i < steps.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 7),
              _stepPill(i, steps[i].title, color),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stepPill(int i, String title, Color color) {
    final done = i < _step;
    final now = i == _step;
    final bg = now
        ? color.withOpacity(0.18)
        : done
            ? AppColors.ok.withOpacity(0.14)
            : Colors.white.withOpacity(0.05);
    final border = now
        ? color.withOpacity(0.55)
        : done
            ? AppColors.ok.withOpacity(0.4)
            : Colors.white.withOpacity(0.08);
    final fg = now
        ? AppColors.text
        : done
            ? AppColors.ok
            : AppColors.muted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 16,
            height: 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done
                  ? AppColors.ok
                  : now
                      ? color
                      : Colors.white.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: done
                ? const Icon(Icons.check, size: 11, color: Colors.black)
                : Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: now ? Colors.white : AppColors.muted,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: now ? FontWeight.w700 : FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  /* --------------------------------------------------------------- alert */

  Widget _alertBox() {
    final kind = _alertKind ?? 'info';
    final color = kind == 'err'
        ? AppColors.err
        : kind == 'ok'
            ? AppColors.ok
            : AppColors.cyan;
    final icon = kind == 'err'
        ? Icons.error_outline
        : kind == 'ok'
            ? Icons.check_circle_outline
            : Icons.info_outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.text,
                ),
                children: <TextSpan>[
                  TextSpan(
                    text: '${_alertTitle ?? ''}  ',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  TextSpan(text: _alertMsg ?? ''),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => setState(_clearAlert),
            child: const Icon(Icons.close, size: 15, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  /* -------------------------------------------------------------- fields */

  Widget _buildField(FieldDef f, Color color) {
    if (f.type == 'checkbox') return _checkboxField(f);
    if (f.type == 'select') return _selectField(f);

    final reveal = _reveal.contains(f.name);
    final inlineHere = _isInline && _s.action.inline == f.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        fieldLabel(f.label, required: f.required, optional: f.optional),
        TextField(
          controller: _ctrl[f.name],
          obscureText: f.type == 'password' && !reveal,
          obscuringCharacter: '•',
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: f.type == 'password'
              ? TextInputType.visiblePassword
              : TextInputType.emailAddress,
          textInputAction:
              inlineHere ? TextInputAction.send : TextInputAction.next,
          onSubmitted: (_) {
            if (inlineHere) _run();
          },
          style: const TextStyle(fontSize: 14, color: AppColors.text),
          decoration: InputDecoration(
            hintText: f.ph,
            suffixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (inlineHere)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: SizedBox(
                      height: 34,
                      child: TextButton.icon(
                        onPressed: _busy ? null : _run,
                        style: TextButton.styleFrom(
                          backgroundColor: color.withOpacity(0.22),
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: _busy
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send, size: 14),
                        label: Text(
                          _s.action.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (f.type == 'password')
                  IconButton(
                    tooltip: reveal ? 'Hide' : 'Show',
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    onPressed: () => setState(() {
                      if (reveal) {
                        _reveal.remove(f.name);
                      } else {
                        _reveal.add(f.name);
                      }
                    }),
                    icon: Icon(
                      reveal ? Icons.visibility_off : Icons.visibility,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (f.hint.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            f.hint,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF6E7690)),
          ),
        ],
      ],
    );
  }

  Widget _selectField(FieldDef f) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        fieldLabel(f.label, required: f.required, optional: f.optional),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.10)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _select[f.name],
              dropdownColor: const Color(0xFF161C30),
              icon: const Icon(Icons.keyboard_arrow_down,
                  size: 20, color: AppColors.muted),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.text,
                fontWeight: FontWeight.w500,
              ),
              items: <DropdownMenuItem<String>>[
                for (final o in f.options)
                  DropdownMenuItem<String>(
                    value: o[0],
                    child: Text(
                      o[1],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
              ],
              onChanged: (String? v) =>
                  setState(() => _select[f.name] = v ?? ''),
            ),
          ),
        ),
        if (f.hint.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            f.hint,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF6E7690)),
          ),
        ],
      ],
    );
  }

  Widget _checkboxField(FieldDef f) {
    final on = _check[f.name] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _check[f.name] = !on),
            child: Ink(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: on
                    ? AppColors.err.withOpacity(0.10)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: on
                      ? AppColors.err.withOpacity(0.45)
                      : Colors.white.withOpacity(0.10),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          f.label,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                            color: AppColors.text,
                          ),
                        ),
                        if (f.ph.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            f.ph,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 46,
                    height: 27,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: on
                          ? AppColors.err
                          : Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      alignment:
                          on ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        width: 21,
                        height: 21,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (f.hint.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            f.hint,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF6E7690)),
          ),
        ],
      ],
    );
  }

  /* ------------------------------------------------------------- actions */

  Widget _actions() {
    final children = <Widget>[];
    if (!_isInline) {
      children.add(
        Expanded(
          child: PrimaryButton(
            label: _s.action.label,
            icon: Icons.arrow_forward,
            busy: _busy,
            danger: widget.tool.danger,
            onPressed: _run,
          ),
        ),
      );
    }
    if (_step > 0) {
      if (children.isNotEmpty) children.add(const SizedBox(width: 10));
      children.add(
        GhostButton(label: 'Back', icon: Icons.arrow_back, onPressed: _back),
      );
    }
    if (children.isEmpty) children.add(const Expanded(child: SizedBox()));

    return Row(children: children);
  }
}
