(** converts a string to a character list *)
let string_to_char_list s =
  let len = String.length s in
  let rec helper i acc =
    if i >= len then acc else helper (i + 1) (acc @ [ s.[i] ])
  in
  helper 0 []

let is_digit c = match c with '0' .. '9' -> true | _ -> false

(** A tree is | "." | "(" tree "<" int_digits ">" tree ")" *)
type tree = Leaf | Node of (tree * int * tree)

let rec string_of_tree = function
  | Leaf -> "."
  | Node (l, v, r) ->
      "( " ^ string_of_tree l ^ " < " ^ string_of_int v ^ " > "
      ^ string_of_tree r ^ " )"

let print_tree t = print_string (string_of_tree t)

type 'a parser = char list -> (char list * 'a) option

let of_value x : 'a parser = fun input -> Some (input, x)

let ( |*> ) (p : 'a parser) (k : 'a -> 'b parser) =
 fun input ->
  match p input with
  | None -> None
  | Some (rest, x) ->
      let new_parser = k x in
      new_parser rest

let ( |>> ) (p : 'a parser) (q : 'b parser) = p |*> fun _ -> q
let fail : 'a parser = fun _ -> None

let first_of_2 p q : 'a parser =
 fun input -> match p input with None -> q input | Some out -> Some out

(** Consumes first character of the given input if it satisfies the given pred.
*)
let satisfy pred : 'a parser =
 fun input ->
  match input with
  | [] -> None
  | a :: rest -> if pred a then Some (rest, a) else None

(** Consumes all consecutive characters of the given input satisfying the given
    pred. Returns a string of the consecutive characters joined *)
let satisfy_many pred : 'a parser =
 fun input ->
  let rec helper l acc =
    match satisfy pred l with
    | None -> (l, acc)
    | Some (rest, c) -> helper rest (acc ^ String.of_char c)
  in
  Some (helper input "")

(** Consumes 1 character of the input if it's equal to the given c *)
let accept_char c = satisfy (fun other_c -> other_c = c)

(** Consumes string s if the given input starts with s *)
let accept_string s =
 fun input ->
  let rec helper i l acc =
    if i >= String.length s then Some (l, acc)
    else
      match accept_char s.[i] l with
      | None -> None
      | Some (rest, c) -> helper (i + 1) rest (acc ^ String.of_char c)
  in
  helper 0 input ""

(** Consumes many chracters of the input if it's equal to the given c *)
let accept_many c = satisfy_many (fun other_c -> other_c = c)

let map (f : 'a -> 'b) (p : 'a parser) = p |*> fun x -> of_value (f x)
let const_map v = map (fun _ -> v)

(** Consumes the next char and does nothing with it *)
let skip p : unit parser = const_map () p

(** Consumes all consecutive spaces *)
let spaces = accept_many ' '

(** p but consumes all consecutive spaces afterwards *)
let lexeme p = p |*> fun x -> spaces |>> of_value x

(** consumes string s and following spaces *)
let symbol s = accept_string s |*> fun x -> const_map x spaces

(** goes through p, r, then q, and the final result is r *)
let between p q r = p |>> r |*> fun x -> const_map x q

(** consumes 0 or any decimal digits starting with a non-zeo decimal degit *)
let digits : 'a parser =
  first_of_2
    ( accept_many '0' |*> fun zeros ->
      accept_char '.' |*> fun dot ->
      satisfy_many is_digit |> map (fun rest_of_digits -> "0." ^ rest_of_digits)
    )
    (satisfy_many (fun x -> match x with '0' .. '9' -> true | _ -> false))

(** digits but parses the entire thing to an int *)
let int_digits =
  map
    (fun x ->
      Printf.printf "digits: %s\n" x;
      int_of_string x)
    digits

(** run the given parser on an input string *)
let run (p : 'a parser) (input : string) = string_to_char_list input |> p

let parse_tree_tests : (string * tree option) list =
  [
    ("", None);
    (".", Some Leaf);
    ("(. < 1 > .)", Some (Node (Leaf, 1, Leaf)));
    ("((. < 5 > .) < 4 > .)", Some (Node (Node (Leaf, 5, Leaf), 4, Leaf)));
  ]

(** parses a tree *)
let rec tree_parser : tree parser =
 fun input ->
  first_of_2
    (symbol "." |> const_map Leaf)
    ( between (symbol "(") (symbol "<") tree_parser |*> fun left ->
      int_digits |*> fun value ->
      between (symbol ">") (symbol ")") tree_parser |*> fun right ->
      of_value (Node (left, value, right)) )
    input
