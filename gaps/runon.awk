/^file / { f=$2; next }
/^line / { ln=$2; sub(":","",ln); first=1; next }
/^  "/ {
  if (!first) next
  s=$0; t=s; sub(/^  "/, "", t); sub(/"  .*/, "", t)
  if (t ~ /^[ \\nt]*$/ || t=="\\n") next
  first=0
  if (s ~ /meta\.dbg\.type/ && t !~ /^(:|:>|of|=|:=)$/) { n++; print f ":" ln ": " t }
}
END { print "lines starting inside an open type region: " n+0 > "/dev/stderr" }
