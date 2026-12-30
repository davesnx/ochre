let read path = In_channel.with_open_bin path In_channel.input_all

let class_role (s : Ochre_semantic.span) text =
  match s.scope with
  | "entity.name.namespace" -> "module"
  | "variable.other.enummember" ->
      if text.[0] = '`' then "polyvariant" else "constructor"
  | "variable.parameter" -> "label"
  | "variable.other.property" -> "field"
  | "entity.name.type" | "entity.name.type.enum" | "entity.name.type.struct" ->
      "type-name"
  | "entity.name.type.interface" -> "module-type"
  | "entity.name.function" -> "function-binding"
  | "variable.other.readwrite" -> "value-binding"
  | "entity.name.type.parameter" ->
      if text.[0] = '\'' then "type-variable" else "abstract-type"
  | other -> "?" ^ other

let agrees crole gscope =
  match (crole, gscope) with
  | ("function-binding" | "value-binding"), "entity.name.function.binding.ocaml"
  | "polyvariant", "constant.language.polymorphic-variant.ocaml"
  | "label", ("variable.parameter.labeled.ocaml" | "variable.parameter.optional.ocaml")
  | "type-variable", ("storage.type.ocaml" | "storage.type.weak.ocaml")
  | "type-name", "support.type.ocaml"
  | "constructor", ("constant.language.boolean.ocaml" | "variable.other.enummember.ocaml")
  | "module", "entity.name.namespace.ocaml"
  | "field", "variable.other.property.ocaml"
  | "type-name", "entity.name.type.ocaml"
  | "abstract-type", "entity.name.type.parameter.ocaml" ->
      true
  | _ -> false

let generic crole gscope =
  match (crole, gscope) with
  | ("module" | "constructor" | "module-type"), "constant.language.capital-identifier.ocaml" -> true
  | _, "source.ocaml" -> true
  | _ -> false

let innermost scopes = List.hd scopes

let () =
  let hl =
    match Ochre.load
        (("ocaml", match Sys.getenv_opt "GRAMMAR" with Some p -> read p | None -> Tm_grammar_ocaml.json)
        :: (match Sys.getenv_opt "IFACE" with Some p -> [ ("ocaml-interface", read p) ] | None -> [])) with
    | Ok h -> h
    | Error e -> failwith (Ochre.Error.to_string e)
  in
  let lang = Result.get_ok (Ochre.lang hl "ocaml") in
  let spans_out = open_out Sys.argv.(1) in
  let extra_out = open_out Sys.argv.(2) in
  let files = Array.to_list (Array.sub Sys.argv 3 (Array.length Sys.argv - 3)) in
  let nfiles = ref 0 and nlines = ref 0 and failed = ref [] in
  List.iter
    (fun path ->
      let src = read path in
      match Ochre_semantic.classify src with
      | Error _ -> failed := path :: !failed
      | Ok spans ->
          incr nfiles;
          let themed = Ochre.highlight ~theme:Ochre.Theme.dark ~lang src in
          let n = String.length src in
          let tok = Array.make (n + 1) None in
          let all_tokens = ref [] in
          List.iter
            (List.iter (fun (t : Ochre.Token.t) ->
                 all_tokens := t :: !all_tokens;
                 for i = t.position.offset to t.position.offset + t.position.length - 1 do
                   if i < n then tok.(i) <- Some t
                 done))
            themed.lines;
          let line_starts = ref [ 0 ] in
          String.iteri (fun i c -> if c = '\n' then line_starts := (i + 1) :: !line_starts) src;
          let starts = Array.of_list (List.rev !line_starts) in
          nlines := !nlines + Array.length starts;
          let line_of off =
            let lo = ref 0 in
            Array.iteri (fun i s -> if s <= off then lo := i) starts;
            !lo
          in
          let line_text l =
            let s = starts.(l) in
            let e = match String.index_from_opt src s '\n' with Some e -> e | None -> n in
            String.sub src s (e - s)
          in
          let marked off len =
            let l = line_of off in
            let s = starts.(l) in
            let lt = line_text l in
            let c = off - s in
            let len = min len (String.length lt - c) in
            String.trim
              (String.sub lt 0 c ^ "«" ^ String.sub lt c len ^ "»"
              ^ String.sub lt (c + len) (String.length lt - c - len))
          in
          let covered = Array.make (n + 1) false in
          List.iter
            (fun (s : Ochre_semantic.span) ->
              for i = s.offset to s.offset + s.length - 1 do covered.(i) <- true done;
              let text = String.sub src s.offset s.length in
              let crole = class_role s text in
              let gscope =
                match tok.(s.offset + s.length - 1) with
                | Some t -> innermost t.scopes
                | None -> "<none>"
              in
              let verdict =
                if agrees crole gscope then "agree"
                else if generic crole gscope then "generic"
                else "wrong"
              in
              Printf.fprintf spans_out "%s\t%d\t%s\t%s\t%s\t%s\t%s\n" path
                (line_of s.offset + 1) crole gscope verdict text
                (marked s.offset s.length))
            spans;
          List.iter
            (fun (t : Ochre.Token.t) ->
              let g = innermost t.scopes in
              let specific =
                match g with
                | "constant.language.capital-identifier.ocaml"
                | "constant.language.polymorphic-variant.ocaml"
                | "entity.name.function.binding.ocaml"
                | "variable.parameter.labeled.ocaml"
                | "variable.parameter.optional.ocaml"
                | "storage.type.ocaml" | "storage.type.weak.ocaml"
                | "support.type.ocaml" | "constant.language.boolean.ocaml"
                | "variable.other.enummember.ocaml" | "entity.name.namespace.ocaml"
                | "variable.other.property.ocaml" | "entity.name.type.ocaml"
                | "entity.name.type.parameter.ocaml" ->
                    true
                | _ -> false
              in
              let o = t.position.offset and len = t.position.length in
              let any = ref false in
              for i = o to o + len - 1 do if i < n && covered.(i) then any := true done;
              if specific && (not !any) && String.trim t.text <> "" then
                Printf.fprintf extra_out "%s\t%d\t%s\t%s\t%s\n" path (line_of o + 1) g
                  (String.trim t.text) (marked o len))
            (List.rev !all_tokens))
    files;
  close_out spans_out;
  close_out extra_out;
  Printf.printf "files_parsed=%d lines=%d failed=%d\n" !nfiles !nlines (List.length !failed);
  List.iter (Printf.printf "failed: %s\n") !failed
