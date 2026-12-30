BEGIN{FS="\t"}
FNR==NR {
  if ($0 ~ /^file /) { f=substr($0,6); next }
  if ($0 ~ /^line /) { ln=$0; sub(/^line /,"",ln); sub(/:.*/,"",ln); next }
  if ($0 ~ /^  "/ && $0 ~ /meta\.dbg\.type/) { t=$0; sub(/^  "/,"",t); sub(/"  .*/,"",t); key[f"\t"ln"\t"t]=1; n++ }
  next
}
($1"\t"$2"\t"$6) in key { c[$3]++ ; if ($3 !~ /^(type-name|module|type-variable|abstract-type|polyvariant)$/) print }
END { print "tokens in type regions: " n > "/dev/stderr"; for (r in c) print "spans in region: " r, c[r] > "/dev/stderr" }
