BEGIN{FS="\t"}
$5!="agree" {
  line=$7; i=index(line,"«"); j=index(line,"»");
  pre=substr(line,1,i-1); suf=substr(line,j+length("»"));
  r=$3; c="other";
  if (r=="module") {
    if (suf ~ /^\./) c="path qualifier (M.x)";
    else if (pre ~ /(^|[^a-z_])module( rec)?[ ]+$/ || pre ~ /(^|[ ])and[ ]+$/) c="module binding name";
    else if (pre ~ /(open!?|include)[ ]+$/) c="open/include target";
    else if (pre ~ /\(module[ ]+$/) c="(module M) pack/unpack";
    else if (pre ~ /=[ ]*$/ ) c="module expr after =";
    else c="other module position";
  } else if (r=="constructor") {
    if (line !~ /->/ && (pre ~ /^(type|and) [^=]*=/ || pre ~ /^\|[ ]*$/) && (suf ~ /^[ ]*$/ || suf ~ /^ of / || suf ~ /^[ ]*\|/ || suf ~ /^[ ]*\(\*/)) c="constructor declaration";
    else if (pre ~ /exception[ ]+$/) c="exception declaration";
    else if (pre ~ /\.$/) c="qualified (M.C)";
    else c="constructor use (expr/pattern)";
  } else if (r=="field") {
    if (pre ~ /\.$/) c="field access (x.f)";
    else if (pre ~ /mutable[ ]+$/ || suf ~ /^[ ]*:/) c="field declaration (f : t)";
    else if (suf ~ /^[ ]*=/) c="record expr/pattern (f = e)";
    else c="punned/other (f; or f })";
  } else if (r=="label") {
    if ($6 ~ /^\?/) c="optional ?x"; else c="labeled ~x";
  } else if (r=="type-name") {
    if (pre ~ /(type|and)( nonrec)?[ ]+(\(.*\)[ ]*|'[a-z_]+[ ]+)?$/) c="type declaration name";
    else if (suf ~ /^\./ ) c="?";
    else if (pre ~ /\.$/) c="qualified reference (M.t)";
    else c="type reference";
  } else if (r ~ /binding/) {
    if (pre ~ /(^|[ ])and[ ]+$/) c="and f";
    else if (pre ~ /let[%a-z_.]+[ ]+$/) c="let%ext f";
    else if (pre ~ /\([ ]*$/) c="let ( op )";
    else if (pre ~ /(external|val)[ ]+$/) c="external/val";
    else c="other";
  }
  key=r" | "$4" | "c; n[key]++; if (ex[key] < 3 && !(($1 SUBSEP line) in seen)) {seen[$1 SUBSEP line]=1; ex[key]++; exs[key]=exs[key] "\n      " $1 ":" $2 ": " line}
}
END{for (k in n) printf "%6d  %s%s\n", n[k], k, exs[k]}
