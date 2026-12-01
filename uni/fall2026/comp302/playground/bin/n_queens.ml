type pos = int * int

let attacks (r1, c1) (r2, c2) =
  r1 = r2 || c1 = c2 || abs (r1 - r2) = abs (c1 - c2)

(* safe squares left after placing a queen on p *)
let prune p a1 _a2 = List.filter (fun q -> not (attacks p q)) a1

(* all squares of an n x n board *)
let generate n =
  List.concat (List.init n (fun r -> List.init n (fun c -> (r, c))))

let n_queens n =
  let rec go k a = if k = 0 then Some [] else go' (k - 1) a []
  and go' k a1 a2 =
    match a1 with
    | [] -> None
    | p :: ps ->
        begin match go k (prune p a1 a2) with
        | Some qs -> Some (p :: qs)
        | None -> go' k ps (p :: a2)
        end
  in
  go n (generate n)

type 'a stream = { head : 'a; tail : unit -> 'a stream }

exception StopIteration

let n_queens_str n =
  let rec go k a success fail =
    if k = 0 then success [] fail else go' (k - 1) a [] success fail
  and go' k a1 a2 success fail =
    match a1 with
    | [] -> fail ()
    | p :: ps ->
        go k (prune p a1 a2)
          (fun qs cont -> success (p :: qs) cont)
          (fun () -> go' k ps (p :: a2) success fail)
  in
  go n (generate n)
    (fun l cont -> { head = l; tail = cont })
    (fun () -> raise StopIteration)

let print_board n b =
  let table = Hashtbl.create (List.length b) in
  let rec populate_table b =
    match b with
    | [] -> ()
    | bb :: bs ->
        Hashtbl.add table bb true;
        populate_table bs
  in
  populate_table b;
  let l =
    List.init n (fun r ->
        List.init n (fun c -> if Hashtbl.mem table (r, c) then "Q" else "_"))
  in
  List.iter
    (fun row -> print_endline (List.fold_left (fun a x -> a ^ x ^ " ") "" row))
    l

let n = 8
(* let b = match n_queens n with Some b -> b | None -> [];; *)
(**)
(* print_board n b *)
let print_next s = 
    s := !s.tail();
    print_board n !s.head;
    print_endline ""


let s = ref ({head = []; tail = (fun () -> n_queens_str n)});;

let rec loop s = 
    try 
        print_next s;
        loop s;
    with StopIteration -> ();;

loop s
