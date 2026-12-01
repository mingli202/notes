open Playground
open Test
open My_parser
open Assert
open Printf

let assert_parsed res exp = assert_to_string_pred (Option.get res |> snd) exp
let get_exp res = Option.get res |> snd
let map_to_char_list = List.map My_parser.string_to_char_list
let assert_tree a b = assert_string (string_of_tree a) (string_of_tree b)

let assert_tree_option a b =
  assert_option a b
    (fun a b -> string_of_tree a = string_of_tree b)
    string_of_tree

let run_my_parsers_tests (t : T.t) =
  T.test_list t "of_value"
    (map_to_char_list [ "5"; "4"; "10" ])
    (fun i ->
      let p = of_value 5 in
      assert_int (get_exp (p i)) 5);

  T.test t "satisfy Some" (fun () ->
      let p = satisfy (fun c -> c = '5') in
      let rest, char =
        p (My_parser.string_to_char_list "50234") |> Option.get
      in
      assert_char char '5';
      assert_arr rest (My_parser.string_to_char_list "0234") String.of_char);

  T.test t "satisfy None" (fun () ->
      let p = satisfy (fun c -> c = '4') in
      match p (My_parser.string_to_char_list "50234") with
      | None -> ()
      | Some _ -> failwith "expected None");

  T.test t "digits" (fun () ->
      let p = My_parser.digits in
      let rest, s =
        p (My_parser.string_to_char_list "50234asdf") |> Option.get
      in
      assert_string s "50234";
      assert_arr rest (My_parser.string_to_char_list "asdf") String.of_char);

  T.test t "digits 1" (fun () ->
      let p = My_parser.digits in
      let rest, s = p (My_parser.string_to_char_list "5") |> Option.get in
      assert_string s "5";
      assert_arr rest (My_parser.string_to_char_list "") String.of_char);

  T.test t "digits with decimal" (fun () ->
      let p = My_parser.digits in
      let rest, s =
        p (My_parser.string_to_char_list "000000.0123asdf") |> Option.get
      in
      assert_string s "0.0123";
      assert_arr rest (My_parser.string_to_char_list "asdf") String.of_char);

  T.test_list t "between"
    [ ("( 502 )", Some 502) ]
    (fun (s, exp) ->
      let p = between (symbol "(") (symbol ")") int_digits in
      match (run p s, exp) with
      | None, None -> ()
      | Some (_, a), Some b -> assert_int a b
      | None, Some _ -> failwith "expected Some but got None"
      | Some _, None -> failwith "expected None but got Some")

let run_hm8_tests (t : T.t) =
  T.test_list t "parse_tree_tests" parse_tree_tests (fun (s, tree) ->
      assert_tree_option (run tree_parser s |> Option.map snd) tree)

let run (t : T.t) =
  T.branch t "my parser" run_my_parsers_tests;
  T.branch t "hm8" run_hm8_tests
