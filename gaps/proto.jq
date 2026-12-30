def L: "[[:lower:]_][[:word:]']*";
def U: "[[:upper:]][[:word:]']*";
def typebody: [
  {"include":"#comments"},
  {"name":"variable.parameter.labeled.ocaml","match":("\\??" + L + "(?=:(?!:))")},
  {"begin":"\\(","end":"\\)","patterns":[{"include":"#typeexpr"}]},
  {"match":("\\b(" + U + ")[[:space:]]*(\\.)"),"captures":{"1":{"name":"entity.name.namespace.ocaml"},"2":{"name":"keyword.other.ocaml punctuation.other.period punctuation.separator.period"}}},
  {"include":"#types"},
  {"name":"keyword.other.ocaml","match":"\\b(of|as|private|mutable|nonrec)\\b"},
  {"name":"keyword.operator.ocaml","match":"->|\\*"},
  {"include":"#literals"},
  {"name":"entity.name.type.ocaml","match":("\\b" + L)},
  {"include":"$self"}
];
.repository.typeexpr = {"patterns": typebody}
| .repository.bindings.patterns = [
    {"comment":"proto: type declaration name","match":("\\b(type)[[:space:]]+(nonrec[[:space:]]+)?(_[[:space:]]+|[+-]?'[[:alpha:]][[:word:]']*[[:space:]]+|\\(.*\\)[[:space:]]+)?(" + L + ")"),
     "captures":{"1":{"name":"keyword.ocaml"},"2":{"name":"keyword.ocaml"},"3":{"patterns":[{"include":"$self"}]},"4":{"name":"entity.name.type.ocaml"}}},
    {"comment":"proto: module name after module","match":("\\b(module)[[:space:]]+(rec[[:space:]]+)?(?!type\\b)(" + U + ")"),
     "captures":{"1":{"name":"keyword.ocaml"},"2":{"name":"keyword.ocaml"},"3":{"name":"entity.name.namespace.ocaml"}}},
    {"comment":"proto: open/include target","match":("\\b(open|include)(!?)[[:space:]]+(" + U + ")(?![[:space:]]*\\.)"),
     "captures":{"1":{"name":"keyword.ocaml"},"2":{"name":"keyword.ocaml"},"3":{"name":"entity.name.namespace.ocaml"}}},
    {"comment":"proto: type annotation","begin":"(?<=[[:space:]])(:)(?=[[:space:]])","beginCaptures":{"1":{"name":"keyword.other.ocaml punctuation.other.colon punctuation.colon"}},
     "end":"(?=[=);,}\\]]|\\b(in|with|and|let)\\b)(?<!-)","patterns":[{"include":"#typeexpr"}]}
  ] + .repository.bindings.patterns
| .repository.operators.patterns = [
    {"comment":"proto: field access","match":("(\\.)(" + L + ")"),"captures":{"1":{"name":"keyword.other.ocaml punctuation.other.period punctuation.separator.period"},"2":{"name":"variable.other.property.ocaml"}}}
  ] + .repository.operators.patterns
| .repository.identifiers.patterns = [
    {"comment":"proto: module qualifier","match":("\\b(" + U + ")[[:space:]]*(\\.)"),"captures":{"1":{"name":"entity.name.namespace.ocaml"},"2":{"name":"keyword.other.ocaml punctuation.other.period punctuation.separator.period"}}}
  ] + (.repository.identifiers.patterns | map(if .name=="constant.language.capital-identifier.ocaml" then .name="variable.other.enummember.ocaml" else . end))
| .repository.literals.patterns |= map(if .comment=="braces" then .patterns = [
    {"comment":"proto: record field","match":("(?:(?<=\\{)|(?<=;)|(?<=\\bwith)|^)[[:space:]]*(?:(mutable)[[:space:]]+)?(" + L + ")(?=[[:space:]]*(?:[:;}]|=(?![=>~!?$&*+\\-/@^|%<:.])))"),
     "captures":{"1":{"name":"keyword.other.ocaml"},"2":{"name":"variable.other.property.ocaml"}}},
    {"include":"$self"}] else . end)
