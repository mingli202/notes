(** assert a = b from the given predicate with a custom to_string function *)
let assert_to_string_pred a b pred to_string =
  if pred a b then ()
  else failwith (Printf.sprintf "%s != %s" (to_string a) (to_string b))

(** assert a = b with a custom to_string function *)
let assert_to_string a b to_string =
  assert_to_string_pred a b (fun x y -> x = y) to_string

(** assert the two given bool are equal *)
let assert_bool a b = assert_to_string a b string_of_bool

(** assert the two given int are equal *)
let assert_int a b = assert_to_string a b string_of_int

(** assert the two given float are equal *)
let assert_float a b = assert_to_string a b string_of_float

(** assert the two given string are equal *)
let assert_string a b = assert_to_string a b (fun a -> a)

(** assert the two given char are equal *)
let assert_char a b = assert_to_string a b String.of_char

(** assert the two given are the same by comparing their string representation
*)
let assert_by_string a b to_string =
  assert_to_string (to_string a) (to_string b)

(** assert the two given option are the same *)
let assert_option a b inner_eq to_string =
  assert_to_string_pred a b
    (fun a b ->
      match (a, b) with
      | Some aa, Some bb -> inner_eq aa bb
      | None, None -> true
      | _ -> false)
    (fun opt -> match opt with None -> "None" | Some v -> to_string v)

let assert_arr a b to_string =
  assert_string
    (Print.arr_to_string a to_string)
    (Print.arr_to_string b to_string)
