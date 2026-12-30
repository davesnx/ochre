#!/bin/sh
set -e
cd "$(dirname "$0")/.."
G=$(opam var prefix)/.opam-switch/sources/tm-grammars.2.0.0/vendor/ocaml.json
jq -f gaps/proto.jq "$G" > gaps/ocaml.proto.json
opam exec -- dune build --root . gaps/gaps.exe gaps/dbg.exe
FILES="test/conformance/samples/ocaml.sample $(find lib cli merlin semantic test -name '*.ml' | sort)"
./_build/default/gaps/gaps.exe gaps/spansA.tsv gaps/extraA.tsv $FILES
IFACE=gaps/ocaml.interface.json ./_build/default/gaps/gaps.exe gaps/spansB.tsv gaps/extraB.tsv $FILES
GRAMMAR=gaps/ocaml.proto.json IFACE=gaps/ocaml.interface.json ./_build/default/gaps/gaps.exe gaps/spansP.tsv gaps/extraP.tsv $FILES
for v in A B P; do
  echo "== $v"
  awk -F'\t' '{t[$3]++; v[$3","$5]++} END{for(r in t) printf "%-17s %5d agree=%5d generic=%5d wrong=%5d\n", r, t[r], v[r",agree"], v[r",generic"], v[r",wrong"]}' gaps/spans$v.tsv | sort -k2 -rn
done
