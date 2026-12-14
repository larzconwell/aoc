let default_instruction = "b"

(*
  range_up_to calls func with an incrementing value from initial
  up to and including max.

  If func returns Some 'a range_up_to will return Some 'a and stop
  calling func. If max is reached and func returns None, then None
  is returned to the caller.
*)
let range_up_to func initial max =
  let rec call len = match func len with
  | Some value -> Some value
  | None ->
    let newlen = len + 1 in
    match newlen > max with
    | true -> None
    | false -> call newlen
  in
  call initial

(*
  fold_lefti is similar to Seq.fold_lefti but for lists, not clear
  why this would exist for Seq but not for List.
*)
let fold_lefti folder acc list =
  let rec fold acc idx = function
  | [] -> acc
  | hd :: tl -> fold (folder acc idx hd) (idx+1) tl
  in
  fold acc 0 list

(*
  fold_lefti_while is similar to Seq.fold_lefti in that it folds
  left on a list into an accumulator providing the value as well
  as the index each list item being folded over.

  fold_lefti_while continues folding as long as the folder function
  returns Some 'a, it stops as soon as the folder function returns
  None.
*)
let fold_lefti_while folder acc list =
  let rec fold acc idx = function
  | [] -> Some acc
  | hd :: tl ->
    match folder acc idx hd with
    | Some newacc -> fold newacc (idx+1) tl
    | None -> None
  in
  fold acc 0 list

(*
  update_idx creates a new list with the value of the given
  index replace with a new value. If the index is invalid
  nothing is replaced.
*)
let update_idx replace_idx replace_value list =
  let folder acc idx value = match idx with
  | idx when idx = replace_idx -> replace_value :: acc
  | _ -> value :: acc
  in
  fold_lefti folder [] list |> List.rev

(*
  get_instructions returns a list of unique instructions found in
  the code excluding ?.
*)
let get_instructions code =
  let unique acc instruction =
    match List.exists (fun instr -> instr = instruction) acc with
    | true -> acc
    | false -> instruction :: acc
  in
  code
    |> String.to_seq
    |> Seq.filter (fun instruction -> instruction != '?')
    |> Seq.fold_left unique []

let code_shorten code =
  let instructions = get_instructions code in
  match List.length instructions with
  | 0 ->
    (* Only has ? so we can return a single instruction as the shortened code. *)
    default_instruction
  | 1 ->
    (*
      Only has ? and one other instruction, so we can return that instruction
      as the shortened code.
    *)
    String.of_char (List.hd instructions)
  | minlen ->
    (* Drop any trailing ? as the leading pattern will fill them out. *)
    let trim =
      code
      |> String.drop_last_while (fun instruction -> instruction = '?')
      |> String.to_seq
      |> List.of_seq
    in
    (*
      Build a pattern with len length from instructions in trim,
      For each non ? instruction in trim we find where it would
      exist in a pattern of len length and update that index in
      the pattern with the instruction, if a different instruction
      already exists at the index we know the pattern is invalid
      and return None, otherwise if we're able to complete a
      pattern using the instructions from trim we return Some 'a.

      The resulting pattern in Some 'a may still include ?, those
      are indices where no non ? instruction was found, and can
      safely be replaced with any valid instruction.
    *)
    let check_repeating_pattern len =
      let folder pattern trim_idx = function
        | '?' -> Some pattern
        | trim_instr ->
          let pattern_idx = trim_idx mod len in
          match List.nth pattern pattern_idx with
          | '?' -> Some (update_idx pattern_idx trim_instr pattern)
          | pattern_instr when pattern_instr != trim_instr -> None
          | _ -> Some pattern
      in
      fold_lefti_while folder (List.init len (fun _ -> '?')) trim
    in
    (*
      Short version may be at minimum the number of unique instructions, and at a
      maximum the entire trimmed code.
    *)
    match range_up_to check_repeating_pattern minlen (List.length trim) with
    | Some short ->
      (*
        There may still be ? in the short pattern, which can be replaced with
        any instruction.
      *)
      short
      |> List.to_seq
      |> String.of_seq
      |> String.replace_all ~sub:"?" ~by:default_instruction
    | None -> code

let input_code_shorten () =
  try
    let code = stdin |> input_line in
    Some (code, code_shorten code)
  with End_of_file -> None
  
let () =
  let rec read count = match input_code_shorten () with
  | Some (code, short_code) ->
    let short_len = String.length short_code in
    Printf.printf "code: \"%s\" (%d) short_code: \"%s\" (%d)\n" code (String.length code) short_code short_len;
    read count + short_len
  | None -> count
  in
  Printf.printf "total: %d\n" (read 0)
