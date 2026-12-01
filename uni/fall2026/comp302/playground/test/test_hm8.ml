open Playground
open Test
open My_parser
open Assert
open Printf

let assert_parsed res exp = assert_to_string_pred (Option.get res |> snd) exp
let get_exp res = Option.get res |> snd
let map_to_char_list = List.map My_parser.string_to_char

let run_my_parsers_tests (t : T.t) =
  T.test_list t "of_value"
    (map_to_char_list [ "5"; "4"; "10" ])
    (fun i ->
      let p = of_value 5 in
      assert_int (get_exp (p i)) 5);

  T.test t "satisfy Some" (fun () ->
      let p = satisfy (fun c -> c = '5') in
      let rest, char = p (My_parser.string_to_char "50234") |> Option.get in
      assert_char char '5';
      assert_arr rest (My_parser.string_to_char "0234") String.of_char);

  T.test t "satisfy None" (fun () ->
      let p = satisfy (fun c -> c = '4') in
      match p (My_parser.string_to_char "50234") with
      | None -> ()
      | Some _ -> failwith "expected None");

  T.test t "digits" (fun () ->
      let p = My_parser.digits in
      let rest, s = p (My_parser.string_to_char "50234asdf") |> Option.get in
      assert_string s "50234";
      assert_arr rest (My_parser.string_to_char "asdf") String.of_char);

  T.test t "digits with decimal" (fun () ->
      let p = My_parser.digits in
      let rest, s =
        p (My_parser.string_to_char "000000.0123asdf") |> Option.get
      in
      assert_string s "0.0123";
      assert_arr rest (My_parser.string_to_char "asdf") String.of_char)

let run (t : T.t) = T.branch t "my parser" run_my_parsers_tests
