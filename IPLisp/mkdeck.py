#!/usr/bin/env python3
"""mkdeck.py: turn IPLisp's free-format IPL-V source into an 80-column card deck.

    mkdeck.py SOURCE.ipl [DECK.card]      (default: SOURCE with .card)

The source is ordinary IPL-V, written one instruction per line without
counting columns, plus a few directives. The deck it makes uses the column
layout of Beyer's IBM 1620 loader and the Lisp IPL-V (IPL-V/iplv.lisp):

    cols  1-40 comment   41 type   43-47 NAME   48 sign   49-50 PQ
    cols 51-55 SYMB      57-61 LINK (numbers right-justified)

Source lines
------------
    ; text            dropped (a source-only comment)
    ;; text           a type-1 comment card
    NAME instr [link] [; comment]     NAME starts in column 1
         instr [link] [; comment]     no NAME: the line starts with a blank

  instr is PQ and SYMB written together, as in the old listings: 10A1, 52H0,
  709-3, 70 (P=7 with blank SYMB). A token that does not start with two
  digits has PQ 00 (J8, 9-3, EVAL). The link is a symbol, or 0, or absent
  (the next card). In data sections:
    NAME 01 value     integer data term (value right-justified in col 61)
    NAME 21"TEXT"     alphanumeric data term (at most 5 characters)

Symbols
-------
  IPL symbols pass through: J8, W0, H5, 9-12, A17, single characters such as
  ( and ), and numbers. Any other name (EVAL, S.OBL, K.ONE) is a mnemonic:
  the first one defined in a code section is given R1, the next R2, ...; in
  a data section D1, D2, .... @NAME is the regional symbol of the Lisp atom
  NAME (see .atom). The deck has comment cards listing every assignment.

Directives
----------
  .title TEXT                   type-9 title card
  .region A0 3000               type-2 region card
  .code / .data                 type-5 headers (routines / data follow)
  .atom NAME [IND=VAL ...]      a built-in Lisp atom: data cards for its head,
                                property list (description list), print name
                                (alphanumeric terms of 5 characters) and value
                                cell. IND and VAL are atom names, @atoms or
                                mnemonics; VALUE=X sets the value cell (default
                                @UNBOUND, or the atom itself for NIL and T).
  .free A1000 A2999             the list S.FREE of unused atom symbols
  .oblist                       the list S.OBL of all .atom atoms
  .start NAME                   the start card; must be last
"""
import re, sys

RAW = re.compile(r'^(9-\d{1,3}|\d+|[A-Z]\d{1,4}|[^A-Z0-9 ;@"])$')
MAX_COMMENT = 35   # cols 6-40
# Beyer's card reader's characters, plus the apostrophe for Lisp's '.
CARD_CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .)+$*-/,(=@|}!"\''


def die(msg, lineno=None):
    sys.exit('mkdeck: %s%s' % ('line %d: ' % lineno if lineno else '', msg))


class Deck:
    def __init__(self):
        self.cards = []
        self.names = {}          # mnemonic -> IPL symbol
        self.atoms = {}          # atom name -> A symbol
        self.atom_order = []
        self.counter = {'R': 0, 'D': 0}
        self.mode = None

    # ---------------------------------------------------------------- symbols
    def define(self, name, lineno):
        if RAW.match(name):
            return name
        if name in self.names:
            die('%s defined twice' % name, lineno)
        region = 'R' if self.mode == 'code' else 'D'
        self.counter[region] += 1
        self.names[name] = '%s%d' % (region, self.counter[region])
        return self.names[name]

    def atom(self, name):
        if name not in self.atoms:
            self.atoms[name] = 'A%d' % (len(self.atoms) + 1)
            self.atom_order.append(name)
        return self.atoms[name]

    def sym(self, tok, lineno):
        if tok == '':
            return ''
        if tok.startswith('@'):
            return self.atom(tok[1:])
        if RAW.match(tok):
            return tok
        return ('?', tok, lineno)      # resolved after the whole file is read

    # ------------------------------------------------------------------ cards
    def card(self, comment='', type_='', name='', sign='', pq='', symb='', link='',
             lineno=None):
        self.cards.append([comment, type_, name, sign, pq, symb, link, lineno])

    def resolve(self, s):
        if isinstance(s, tuple):
            _, tok, lineno = s
            if tok not in self.names:
                die('undefined symbol %s' % tok, lineno)
            return self.names[tok]
        return s

    def render(self):
        out = []
        for comment, type_, name, sign, pq, symb, link, lineno in self.cards:
            name, symb, link = self.resolve(name), self.resolve(symb), self.resolve(link)
            for f, w in ((name, 5), (symb, 5), (link, 5)):
                if len(f) > w:
                    die('field %r longer than %d columns' % (f, w), lineno)
            comment = ''.join(ch if ch in CARD_CHARS else ' ' for ch in comment.upper())
            comment = comment.replace(';', ' ')[:MAX_COMMENT]
            line = [' '] * 80
            def put(col, text):
                for i, ch in enumerate(text):
                    line[col - 1 + i] = ch
            put(6, comment)
            put(41, type_)
            put(43, name)
            put(48, sign)
            put(49, pq)
            put(51, symb)
            if link.lstrip('-').isdigit():
                put(62 - len(link), link)
            else:
                put(57, link)
            text = ''.join(line).rstrip()
            bad = set(text) - set(CARD_CHARS)
            if bad:
                die('characters %s not allowed on a card' % ''.join(sorted(bad)), lineno)
            out.append(text)
        return out


def split_comment(line):
    # A ; inside a 21"..." term is text, not a comment.
    m = re.match(r'^([^;"]*(?:"[^"]*"[^;"]*)*)(;.*)?$', line)
    code, comment = m.group(1), (m.group(2) or '')
    return code, comment.lstrip(';').strip()


def pname_chunks(name):
    return [name[i:i + 5] for i in range(0, len(name), 5)] or ['']


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    src = sys.argv[1]
    dst = sys.argv[2] if len(sys.argv) > 2 else re.sub(r'\.[^.]*$', '', src) + '.card'
    d = Deck()
    atom_specs = []
    lines = open(src).read().splitlines()
    for lineno, raw in enumerate(lines, 1):
        if raw.strip() == '':
            continue
        if raw.lstrip().startswith(';;'):
            d.card(raw.lstrip()[2:].strip(), '1', lineno=lineno)
            continue
        if raw.lstrip().startswith(';'):
            continue
        code, comment = split_comment(raw)
        if code.startswith('.'):
            parts = code.split()
            dname, args = parts[0], parts[1:]
            if dname == '.title':
                d.card(' '.join(args), '9', lineno=lineno)
            elif dname == '.region':
                d.card(comment or 'REGION', '2', args[0], link=args[1], lineno=lineno)
            elif dname == '.code':
                d.mode = 'code'
                d.card(comment or 'ROUTINES', '5', pq='00', lineno=lineno)
            elif dname == '.data':
                d.mode = 'data'
                d.card(comment or 'DATA', '5', pq='01', lineno=lineno)
            elif dname == '.atom':
                if d.mode != 'data':
                    die('.atom outside a data section', lineno)
                props = []
                for a in args[1:]:
                    k, v = a.split('=', 1)
                    props.append((k, v))
                atom_specs.append((args[0], props, lineno))
                d.atom(args[0])
                d.card('ATOM ' + args[0], '', ('ATOMHEAD', args[0]), lineno=lineno)  # placeholder
            elif dname == '.free':
                lo, hi = int(args[0][1:]), int(args[1][1:])
                name = d.define('S.FREE', lineno)
                d.card('FREE ATOM SYMBOLS', '', name, pq='00', symb='0', lineno=lineno)
                for n in range(lo, hi + 1):
                    d.card('', '', '', pq='00', symb='A%d' % n, link='0' if n == hi else '',
                           lineno=lineno)
            elif dname == '.oblist':
                d.card('OBLIST', '', ('OBLIST',), lineno=lineno)   # placeholder
            elif dname == '.start':
                d.card(comment or 'START', '5', symb=d.sym(args[0], lineno), lineno=lineno)
            else:
                die('unknown directive ' + dname, lineno)
            continue
        if d.mode is None:
            die('instruction before .code or .data', lineno)
        toks = re.findall(r'[^\s"]*"[^"]*"\S*|\S+', code)
        if not toks:
            continue
        name = ''
        if not raw[0].isspace():
            name = d.define(toks[0], lineno)
            toks = toks[1:]
        if not toks:
            die('no instruction', lineno)
        instr, rest = toks[0], toks[1:]
        m = re.match(r'^(\d\d)(.*)$', instr)
        if m:
            pq, symb = m.group(1), m.group(2)
        else:
            pq, symb = '', instr
        sign = ''
        if d.mode == 'data' and pq == '01':
            if len(rest) != 1:
                die('integer data term needs one value', lineno)
            v = rest[0]
            if v.startswith('-'):
                sign, v = '-', v[1:]
            d.card(comment, '', name, sign, pq, '', v, lineno)
            continue
        if pq == '21' and d.mode == 'data':
            t = re.match(r'^"(.{0,5})"$', symb)
            if not t:
                die('alphanumeric term must be 21"TEXT" (<= 5 chars)', lineno)
            d.card(comment, '', name, '', '21', t.group(1).ljust(5) if t.group(1) == '' else t.group(1),
                   rest[0] if rest else '', lineno)
            continue
        if len(rest) > 1:
            die('too many fields', lineno)
        link = d.sym(rest[0], lineno) if rest else ''
        d.card(comment, '', name, '', pq, d.sym(symb, lineno), link, lineno)

    # Expand the .atom and .oblist placeholders now that all atoms are known.
    final = []
    specs = {a: (props, ln) for a, props, ln in atom_specs}
    for c in d.cards:
        name = c[2]
        if isinstance(name, tuple) and name[0] == 'ATOMHEAD':
            aname = name[1]
            props, lineno = specs[aname]
            asym = d.atoms[aname]
            final.append([('ATOM ' + aname)[:MAX_COMMENT], '', asym, '', '00', '9-0', '0', lineno])
            pv = dict(props)
            value = pv.pop('VALUE', aname if aname in ('NIL', 'T') else 'UNBOUND')
            plist = [('PNAME', '9-1')] + [(k, v) for k, v in pv.items()] + [('VALUE', '9-2')]
            final.append(['', '', '9-0', '', '00', '0', '', lineno])
            for i, (k, v) in enumerate(plist):
                last = i == len(plist) - 1
                ksym = d.atom(k)
                if v.startswith('9-'):
                    vsym = v
                elif v.startswith('@'):
                    vsym = d.atom(v[1:])
                elif RAW.match(v):
                    vsym = v
                else:
                    vsym = ('?', v, lineno)
                final.append(['', '', '', '', '00', ksym, '', lineno])
                final.append(['', '', '', '', '00', vsym, '0' if last else '', lineno])
            chunks = pname_chunks(aname)
            final.append(['', '', '9-1', '', '00', '0', '', lineno])
            for i, ch in enumerate(chunks):
                final.append(['', '', '', '', '00', '9-%d' % (10 + i),
                              '0' if i == len(chunks) - 1 else '', lineno])
            final.append(['', '', '9-2', '', '00', d.atom(value), '0', lineno])
            for i, ch in enumerate(chunks):
                final.append(['', '', '9-%d' % (10 + i), '', '21', ch, '0', lineno])
        elif isinstance(name, tuple) and name[0] == 'OBLIST':
            oname = d.define('S.OBL', c[7])
            final.append(['OBLIST', '', oname, '', '00', '0', '', c[7]])
            for i, a in enumerate(d.atom_order):
                final.append(['', '', '', '', '00', d.atoms[a],
                              '0' if i == len(d.atom_order) - 1 else '', c[7]])
        else:
            final.append(c)
    # Every atom named anywhere must have been defined with .atom.
    undefined = [a for a in d.atom_order if a not in specs]
    if undefined:
        die('atoms used but not defined with .atom: ' + ' '.join(undefined))
    d.cards = final
    body = d.render()
    legend = []
    for k, v in sorted(d.names.items(), key=lambda kv: (kv[1][0], int(kv[1][1:]))):
        legend.append(('     %-5s = %s' % (v, k))[:40].rstrip().ljust(40) + '1')
    for a in d.atom_order:
        legend.append(('     %-5s = ATOM %s' % (d.atoms[a], a))[:40].rstrip().ljust(40) + '1')
    # The title card stays first.
    if body and len(body[0]) > 40 and body[0][40] == '9':
        body = body[:1] + legend + body[1:]
    else:
        body = legend + body
    with open(dst, 'w') as f:
        f.write('\n'.join(body) + '\n')
    print('mkdeck: %s -> %s (%d cards, %d routines, %d data, %d atoms)'
          % (src, dst, len(body), d.counter['R'], d.counter['D'], len(d.atoms)), file=sys.stderr)


if __name__ == '__main__':
    main()
