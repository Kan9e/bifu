/// 纯 Dart 的 LaTeX → 可读 Unicode 文本渲染器。
///
/// 知乎正文里的公式以 `equation?tex=...` 的 SVG 图片返回，Flutter 的 `Image`
/// 无法解码。这里不引入任何第三方依赖，只把常见 LaTeX 转成“读得懂”的文本，
/// 作为公式展示的兜底；目标是永不抛异常、不把原始反斜杠丢给用户。
String latexToReadableText(String tex) {
  final input = tex.trim();
  if (input.isEmpty) return '';
  final parsed = _LatexParser(input).parseSequence();
  return _tidy(parsed);
}

const Map<String, String> _latexSymbols = {
  // 希腊字母
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'epsilon': 'ε',
  'varepsilon': 'ε',
  'zeta': 'ζ',
  'eta': 'η',
  'theta': 'θ',
  'vartheta': 'ϑ',
  'iota': 'ι',
  'kappa': 'κ',
  'varkappa': 'ϰ',
  'lambda': 'λ',
  'mu': 'μ',
  'nu': 'ν',
  'xi': 'ξ',
  'omicron': 'ο',
  'pi': 'π',
  'varpi': 'ϖ',
  'rho': 'ρ',
  'varrho': 'ϱ',
  'sigma': 'σ',
  'varsigma': 'ς',
  'tau': 'τ',
  'upsilon': 'υ',
  'phi': 'φ',
  'varphi': 'φ',
  'chi': 'χ',
  'psi': 'ψ',
  'omega': 'ω',
  'Gamma': 'Γ',
  'Delta': 'Δ',
  'Theta': 'Θ',
  'Lambda': 'Λ',
  'Xi': 'Ξ',
  'Pi': 'Π',
  'Sigma': 'Σ',
  'Upsilon': 'Υ',
  'Phi': 'Φ',
  'Psi': 'Ψ',
  'Omega': 'Ω',
  // 大型运算符
  'sum': '∑',
  'prod': '∏',
  'coprod': '∐',
  'int': '∫',
  'iint': '∬',
  'iiint': '∭',
  'oint': '∮',
  'bigcup': '⋃',
  'bigcap': '⋂',
  'bigoplus': '⨁',
  'bigotimes': '⨂',
  // 二元运算符与关系符
  'pm': '±',
  'mp': '∓',
  'times': '×',
  'div': '÷',
  'cdot': '·',
  'ast': '∗',
  'star': '⋆',
  'circ': '∘',
  'bullet': '•',
  'oplus': '⊕',
  'ominus': '⊖',
  'otimes': '⊗',
  'oslash': '⊘',
  'le': '≤',
  'leq': '≤',
  'ge': '≥',
  'geq': '≥',
  'neq': '≠',
  'ne': '≠',
  'equiv': '≡',
  'approx': '≈',
  'sim': '∼',
  'simeq': '≃',
  'cong': '≅',
  'propto': '∝',
  'll': '≪',
  'gg': '≫',
  'subset': '⊂',
  'supset': '⊃',
  'subseteq': '⊆',
  'supseteq': '⊇',
  'in': '∈',
  'notin': '∉',
  'ni': '∋',
  'forall': '∀',
  'exists': '∃',
  'nexists': '∄',
  'emptyset': '∅',
  'varnothing': '∅',
  'infty': '∞',
  'partial': '∂',
  'nabla': '∇',
  'to': '→',
  'rightarrow': '→',
  'leftarrow': '←',
  'gets': '←',
  'leftrightarrow': '↔',
  'Rightarrow': '⇒',
  'Leftarrow': '⇐',
  'Leftrightarrow': '⇔',
  'iff': '⇔',
  'implies': '⇒',
  'mapsto': '↦',
  'uparrow': '↑',
  'downarrow': '↓',
  'nearrow': '↗',
  'searrow': '↘',
  'angle': '∠',
  'perp': '⊥',
  'parallel': '∥',
  'mid': '|',
  'nmid': '∤',
  'triangle': '△',
  'square': '□',
  'diamond': '◇',
  'degree': '°',
  'prime': '′',
  'hbar': 'ℏ',
  'ell': 'ℓ',
  'Re': 'ℜ',
  'Im': 'ℑ',
  'aleph': 'ℵ',
  'wp': '℘',
  'dots': '…',
  'ldots': '…',
  'cdots': '⋯',
  'vdots': '⋮',
  'ddots': '⋱',
  'langle': '⟨',
  'rangle': '⟩',
  'lfloor': '⌊',
  'rfloor': '⌋',
  'lceil': '⌈',
  'rceil': '⌉',
  'lvert': '|',
  'rvert': '|',
  'vert': '|',
  'Vert': '‖',
  '|': '‖',
  'because': '∵',
  'therefore': '∴',
  'coloneqq': '≔',
};

const Set<String> _latexFunctions = {
  'sin',
  'cos',
  'tan',
  'cot',
  'sec',
  'csc',
  'arcsin',
  'arccos',
  'arctan',
  'sinh',
  'cosh',
  'tanh',
  'coth',
  'log',
  'ln',
  'lg',
  'exp',
  'lim',
  'max',
  'min',
  'sup',
  'inf',
  'det',
  'dim',
  'ker',
  'deg',
  'gcd',
  'hom',
  'arg',
  'Pr',
  'mod',
};

const Map<String, String> _superscripts = {
  '0': '⁰',
  '1': '¹',
  '2': '²',
  '3': '³',
  '4': '⁴',
  '5': '⁵',
  '6': '⁶',
  '7': '⁷',
  '8': '⁸',
  '9': '⁹',
  '+': '⁺',
  '-': '⁻',
  '−': '⁻',
  '=': '⁼',
  '(': '⁽',
  ')': '⁾',
  'a': 'ᵃ',
  'b': 'ᵇ',
  'c': 'ᶜ',
  'd': 'ᵈ',
  'e': 'ᵉ',
  'f': 'ᶠ',
  'g': 'ᵍ',
  'h': 'ʰ',
  'i': 'ⁱ',
  'j': 'ʲ',
  'k': 'ᵏ',
  'l': 'ˡ',
  'm': 'ᵐ',
  'n': 'ⁿ',
  'o': 'ᵒ',
  'p': 'ᵖ',
  'r': 'ʳ',
  's': 'ˢ',
  't': 'ᵗ',
  'u': 'ᵘ',
  'v': 'ᵛ',
  'w': 'ʷ',
  'x': 'ˣ',
  'y': 'ʸ',
  'z': 'ᶻ',
  'A': 'ᴬ',
  'B': 'ᴮ',
  'D': 'ᴰ',
  'E': 'ᴱ',
  'G': 'ᴳ',
  'H': 'ᴴ',
  'I': 'ᴵ',
  'J': 'ᴶ',
  'K': 'ᴷ',
  'L': 'ᴸ',
  'M': 'ᴹ',
  'N': 'ᴺ',
  'O': 'ᴼ',
  'P': 'ᴾ',
  'R': 'ᴿ',
  'T': 'ᵀ',
  'U': 'ᵁ',
  'V': 'ⱽ',
  'W': 'ᵂ',
  'α': 'ᵅ',
  'β': 'ᵝ',
  'γ': 'ᵞ',
  'δ': 'ᵟ',
  'θ': 'ᶿ',
  'φ': 'ᵠ',
  'χ': 'ᵡ',
};

const Map<String, String> _subscripts = {
  '0': '₀',
  '1': '₁',
  '2': '₂',
  '3': '₃',
  '4': '₄',
  '5': '₅',
  '6': '₆',
  '7': '₇',
  '8': '₈',
  '9': '₉',
  '+': '₊',
  '-': '₋',
  '−': '₋',
  '=': '₌',
  '(': '₍',
  ')': '₎',
  'a': 'ₐ',
  'e': 'ₑ',
  'h': 'ₕ',
  'i': 'ᵢ',
  'j': 'ⱼ',
  'k': 'ₖ',
  'l': 'ₗ',
  'm': 'ₘ',
  'n': 'ₙ',
  'o': 'ₒ',
  'p': 'ₚ',
  'r': 'ᵣ',
  's': 'ₛ',
  't': 'ₜ',
  'u': 'ᵤ',
  'v': 'ᵥ',
  'x': 'ₓ',
  'β': 'ᵦ',
  'γ': 'ᵧ',
  'ρ': 'ᵨ',
  'φ': 'ᵩ',
  'χ': 'ᵪ',
};

const Map<String, String> _blackboardLetters = {
  'R': 'ℝ',
  'N': 'ℕ',
  'Z': 'ℤ',
  'Q': 'ℚ',
  'C': 'ℂ',
  'P': 'ℙ',
  'H': 'ℍ',
};

bool _isLetter(String ch) {
  final code = ch.codeUnitAt(0);
  return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
}

bool _isSpace(String ch) {
  final code = ch.codeUnitAt(0);
  return code == 32 || code == 9 || code == 10 || code == 13;
}

/// 规整最终文本：行内空白折叠为单空格、每行去首尾空白、删掉空行。
String _tidy(String raw) {
  final lines = raw
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'[ \t\r]+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
  return lines
      .replaceAll('( ', '(')
      .replaceAll(' )', ')')
      .replaceAll('[ ', '[')
      .replaceAll(' ]', ']')
      .trim();
}

class _LatexParser {
  _LatexParser(this.source);

  final String source;
  int _pos = 0;

  bool get _atEnd => _pos >= source.length;
  String get _peek => _atEnd ? '' : source[_pos];

  void _skipSpaces() {
    while (!_atEnd && _isSpace(source[_pos])) {
      _pos++;
    }
  }

  String parseSequence({bool stopAtBrace = false, String? stopEnv}) {
    final out = StringBuffer();
    while (!_atEnd) {
      final ch = source[_pos];
      if (ch == '}') {
        _pos++;
        if (stopAtBrace) break;
        continue;
      }
      if (ch == '{') {
        _pos++;
        out.write(parseSequence(stopAtBrace: true, stopEnv: stopEnv));
        continue;
      }
      if (ch == '\\') {
        final cmd = _peekCommand();
        if (cmd == 'end' && stopEnv != null) {
          _pos += 4; // \end
          final env = _readEnvName();
          if (env == stopEnv) break;
          continue;
        }
        out.write(_handleCommand());
        continue;
      }
      if (ch == '^' || ch == '_') {
        _pos++;
        final raw = _readScriptArg();
        out.write(_asScript(raw, superscript: ch == '^'));
        continue;
      }
      if (ch == "'") {
        _pos++;
        out.write('′');
        continue;
      }
      if (ch == '&') {
        _pos++;
        out.write('  ');
        continue;
      }
      if (ch == '%') {
        // 未转义的 % 是注释，吃到行尾。
        while (!_atEnd && source[_pos] != '\n') {
          _pos++;
        }
        continue;
      }
      if (ch == '~') {
        _pos++;
        out.write(' ');
        continue;
      }
      if (ch == r'$') {
        _pos++;
        continue;
      }
      if (_isSpace(ch)) {
        _skipSpaces();
        out.write(' ');
        continue;
      }
      out.write(ch);
      _pos++;
    }
    return out.toString();
  }

  /// 只看当前 `\` 后面的命令名（不移动位置）。
  String _peekCommand() {
    var i = _pos + 1;
    if (i >= source.length) return '';
    if (!_isLetter(source[i])) return source[i];
    final start = i;
    while (i < source.length && _isLetter(source[i])) {
      i++;
    }
    return source.substring(start, i);
  }

  String _handleCommand() {
    _pos++; // 反斜杠
    if (_atEnd) return '';
    final ch = _peek;
    if (!_isLetter(ch)) {
      _pos++;
      return _controlSymbol(ch);
    }
    final start = _pos;
    while (!_atEnd && _isLetter(_peek)) {
      _pos++;
    }
    return _command(source.substring(start, _pos));
  }

  String _controlSymbol(String ch) {
    switch (ch) {
      case ',':
      case ';':
      case ':':
      case '>':
      case ' ':
        return ' ';
      case '!':
        return '';
      case '\\':
        return '\n';
      case '{':
      case '}':
      case '%':
      case r'$':
      case '&':
      case '#':
      case '_':
      case '|':
        return ch == '&' ? '&' : ch;
      case '(':
      case ')':
      case '[':
      case ']':
        return '';
      default:
        // 未知控制符：丢掉反斜杠本身，保留字符。
        return ch;
    }
  }

  String _command(String name) {
    switch (name) {
      case 'frac':
      case 'dfrac':
      case 'tfrac':
      case 'cfrac':
        final numerator = _readArg();
        final denominator = _readArg();
        return '${_wrapFractionPart(numerator)}/${_wrapFractionPart(denominator)}';
      case 'sqrt':
        final index = _readOptionalArg();
        final inner = _readArg();
        final rootIndex = (index == null || index.isEmpty) ? '' : '[$index]';
        return '√$rootIndex($inner)';
      case 'binom':
      case 'dbinom':
      case 'tbinom':
        final n = _readArg();
        final k = _readArg();
        return 'C($n, $k)';
      case 'text':
      case 'textrm':
      case 'textnormal':
      case 'textup':
      case 'mbox':
      case 'textbf':
      case 'textit':
      case 'textsf':
      case 'texttt':
      case 'emph':
        return _readTextArg();
      case 'mathrm':
      case 'mathbf':
      case 'mathit':
      case 'mathsf':
      case 'mathtt':
      case 'mathcal':
      case 'mathscr':
      case 'mathfrak':
      case 'boldsymbol':
      case 'bm':
      case 'pmb':
      case 'operatorname':
      case 'mathop':
      case 'mathrel':
      case 'mathbin':
      case 'boxed':
      case 'underline':
      case 'overline':
      case 'underbrace':
      case 'overbrace':
      case 'widehat':
      case 'widetilde':
      case 'hat':
      case 'bar':
      case 'vec':
      case 'dot':
      case 'ddot':
      case 'tilde':
      case 'check':
      case 'breve':
      case 'substack':
        if (_peek == '*') _pos++;
        return _readArg();
      case 'mathbb':
        if (_peek == '*') _pos++;
        final letters = _readArg();
        return letters
            .split('')
            .map((c) => _blackboardLetters[c] ?? c)
            .join();
      case 'left':
      case 'right':
        return _readDelimiter();
      case 'big':
      case 'Big':
      case 'bigg':
      case 'Bigg':
      case 'bigl':
      case 'bigr':
      case 'Bigl':
      case 'Bigr':
      case 'biggl':
      case 'biggr':
      case 'Biggl':
      case 'Biggr':
      case 'middle':
        return _readDelimiter();
      case 'begin':
        final env = _readEnvName();
        if (env == 'array' || env == 'tabular') {
          _readGroupRaw(); // 列格式，如 {cc}
        }
        _readOptionalArg(); // 位置参数，如 [t]
        final body = parseSequence(stopEnv: env);
        return _wrapEnvironment(env, body);
      case 'end':
        _readEnvName();
        return '';
      case 'label':
      case 'hspace':
      case 'vspace':
      case 'phantom':
      case 'hphantom':
      case 'vphantom':
      case 'color':
      case 'cline':
        if (_peek == '*') _pos++;
        _readArg();
        return '';
      case 'textcolor':
        _readArg();
        return _readArg();
      case 'tag':
        return ' (${_readTextArg()})';
      case 'pmod':
        return ' (mod ${_readArg()})';
      case 'overset':
      case 'underset':
      case 'stackrel':
        _readArg();
        return _readArg();
      case 'limits':
      case 'nolimits':
      case 'displaystyle':
      case 'textstyle':
      case 'scriptstyle':
      case 'scriptscriptstyle':
      case 'nonumber':
      case 'notag':
      case 'hline':
      case 'relax':
        return '';
      case 'quad':
        return '  ';
      case 'qquad':
        return '    ';
      case 'not':
        return '¬';
      default:
        if (_latexSymbols.containsKey(name)) return _latexSymbols[name]!;
        if (_latexFunctions.contains(name)) return name;
        // 未知命令：去掉反斜杠输出命令名，绝不把原始 TeX 丢给用户。
        return name;
    }
  }

  String _readTextArg() {
    _skipSpaces();
    final raw = _readGroupRaw();
    if (raw == null) return _readArg();
    return _unescapeText(raw);
  }

  String _unescapeText(String raw) {
    final out = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (ch == '\\' && i + 1 < raw.length) {
        final next = raw[i + 1];
        if (r'{}%$&#_ '.contains(next)) {
          out.write(next);
          i++;
          continue;
        }
      }
      if (ch == '~') {
        out.write(' ');
        continue;
      }
      if (ch == r'$') continue;
      out.write(ch);
    }
    return out.toString();
  }

  /// 读取一个参数：`{...}` 组或单个 token。
  String _readArg() {
    _skipSpaces();
    if (_atEnd) return '';
    final ch = _peek;
    if (ch == '{') {
      _pos++;
      return parseSequence(stopAtBrace: true);
    }
    if (ch == '\\') return _handleCommand();
    _pos++;
    return ch;
  }

  String? _readOptionalArg() {
    final save = _pos;
    _skipSpaces();
    if (_atEnd || _peek != '[') {
      _pos = save;
      return null;
    }
    _pos++;
    final start = _pos;
    var depth = 0;
    while (!_atEnd) {
      final ch = source[_pos];
      if (ch == '[') depth++;
      if (ch == ']') {
        if (depth == 0) {
          final raw = source.substring(start, _pos);
          _pos++;
          return latexToReadableText(raw);
        }
        depth--;
      }
      _pos++;
    }
    return null;
  }

  /// 读取一个原始 `{...}` 组（保留内部反斜杠转义，交给调用方决定如何处理）。
  String? _readGroupRaw() {
    _skipSpaces();
    if (_atEnd || _peek != '{') return null;
    _pos++;
    var depth = 1;
    final buffer = StringBuffer();
    while (!_atEnd) {
      final ch = source[_pos];
      if (ch == '\\' && _pos + 1 < source.length) {
        buffer.write(ch);
        buffer.write(source[_pos + 1]);
        _pos += 2;
        continue;
      }
      if (ch == '{') {
        depth++;
        buffer.write(ch);
        _pos++;
        continue;
      }
      if (ch == '}') {
        depth--;
        _pos++;
        if (depth == 0) break;
        buffer.write(ch);
        continue;
      }
      buffer.write(ch);
      _pos++;
    }
    return buffer.toString();
  }

  String _readEnvName() {
    _skipSpaces();
    if (_peek == '{') return _readGroupRaw() ?? '';
    final start = _pos;
    while (!_atEnd && _isLetter(_peek)) {
      _pos++;
    }
    return source.substring(start, _pos);
  }

  String _readDelimiter() {
    _skipSpaces();
    if (_atEnd) return '';
    final ch = _peek;
    if (ch == '.') {
      _pos++;
      return '';
    }
    if (ch == '\\') {
      _pos++;
      if (_atEnd) return '';
      if (!_isLetter(_peek)) {
        final symbol = _peek;
        _pos++;
        if (symbol == '{' || symbol == '}') return symbol;
        if (symbol == '|') return '‖';
        return _controlSymbol(symbol);
      }
      final start = _pos;
      while (!_atEnd && _isLetter(_peek)) {
        _pos++;
      }
      final name = source.substring(start, _pos);
      return _latexSymbols[name] ?? name;
    }
    _pos++;
    return ch;
  }

  String _readScriptArg() {
    _skipSpaces();
    if (_atEnd) return '';
    if (_peek == '{') {
      _pos++;
      return parseSequence(stopAtBrace: true);
    }
    if (_peek == '\\') return _handleCommand();
    final ch = _peek;
    _pos++;
    return ch;
  }

  String _asScript(String raw, {required bool superscript}) {
    final text = raw.replaceAll(RegExp(r'\s+'), '');
    if (text.isEmpty) return '';
    final table = superscript ? _superscripts : _subscripts;
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final mapped = table[String.fromCharCode(rune)];
      if (mapped == null) {
        // 有字符没有对应的 Unicode 上下标：退回 ^(...) / _(...) 写法。
        return superscript ? '^($text)' : '_($text)';
      }
      buffer.write(mapped);
    }
    return buffer.toString();
  }

  String _wrapFractionPart(String part) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) return '';
    // 纯数字（如 2、3.14）无需括号；字母分子分母保留括号更易读：\frac{a}{b} → (a)/(b)。
    if (RegExp(r'^[0-9.]+$').hasMatch(trimmed)) return trimmed;
    return '($trimmed)';
  }

  String _wrapEnvironment(String env, String body) {
    final content = body.trim();
    switch (env) {
      case 'pmatrix':
        return '($content)';
      case 'bmatrix':
        return '[$content]';
      case 'Bmatrix':
        return '{$content}';
      case 'vmatrix':
        return '|$content|';
      case 'Vmatrix':
        return '‖$content‖';
      case 'cases':
      case 'dcases':
      case 'rcases':
        return '{$content}';
      default:
        return content;
    }
  }
}
