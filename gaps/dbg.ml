let read path = In_channel.with_open_bin path In_channel.input_all
let () =
  let hl = Result.get_ok (Ochre.load
        (("ocaml", match Sys.getenv_opt "GRAMMAR" with Some p -> read p | None -> Tm_grammar_ocaml.json)
        :: (match Sys.getenv_opt "IFACE" with Some p -> [ ("ocaml-interface", read p) ] | None -> []))) in
  let lang = Result.get_ok (Ochre.lang hl "ocaml") in
  print_string (Ochre.to_debug_tokens (Ochre.highlight ~theme:Ochre.Theme.dark ~lang (In_channel.with_open_bin Sys.argv.(1) In_channel.input_all)))
