open Types
open Values
open Expressions
open Contexts
open LlbcAst
open Utils
open TypesUtils
open ValuesUtils

(* TODO: we should probably rename the file to ContextsUtils *)

(** The local logger *)
let log = Logging.interp_log

(** Wrapper around {!Charon.GAstUtils.get_target_information} that handles
    multi-layout crates by raising a recoverable [CFailure] instead of an
    uncaught [Failure]. *)
let get_target_information (span : Meta.span) (crate : LlbcAst.crate) =
  try Charon.GAstUtils.get_target_information crate
  with Failure _ ->
    [%craise] span
      "Multi-target crate with different layouts (e.g., mixed 32-bit and \
       64-bit targets): cannot determine a unique target pointer size"

let get_target_min_ptr_size (crate : LlbcAst.crate) : int =
  match crate.target_information with
  | (_, info) :: infos ->
      let min = ref info.target_pointer_size in
      List.iter
        (fun (_, info) ->
          if info.target_pointer_size < !min then
            min := info.target_pointer_size)
        infos;
      !min
  | _ -> [%craise_opt_span] None "Unexpected"

let get_target_ptr_size (span : Meta.span) (crate : LlbcAst.crate) =
  match crate.target_information with
  | [ (_, info) ] -> info.target_pointer_size
  | (_, info) :: rest
    when List.for_all
           (fun (_, i) -> i.target_pointer_size = info.target_pointer_size)
           rest ->
      (* All targets agree on the layout — safe to use any one. *)
      info.target_pointer_size
  | _ ->
      [%craise] span
        "Multi-target crate with different pointer sizes (e.g., mixed 32-bit \
         and 64-bit targets): cannot determine a unique target pointer size"

(** Some utilities *)

let eval_ctx_to_string = Print.Contexts.eval_ctx_to_string
let name_to_string = Print.EvalCtx.name_to_string
let real_var_binder_to_string = Print.EvalCtx.real_var_binder_to_string
let symbolic_value_to_string = Print.EvalCtx.symbolic_value_to_string

let symbolic_value_id_to_pretty_string =
  Print.Values.symbolic_value_id_to_pretty_string

let borrow_content_to_string = Print.EvalCtx.borrow_content_to_string
let loan_content_to_string = Print.EvalCtx.loan_content_to_string
let aborrow_content_to_string = Print.EvalCtx.aborrow_content_to_string
let eborrow_content_to_string = Print.EvalCtx.eborrow_content_to_string
let aproj_borrows_to_string = Print.EvalCtx.aproj_borrows_to_string
let aproj_loans_to_string = Print.EvalCtx.aproj_loans_to_string
let aloan_content_to_string = Print.EvalCtx.aloan_content_to_string
let eloan_content_to_string = Print.EvalCtx.eloan_content_to_string
let symbolic_proj_to_string = Print.EvalCtx.symbolic_proj_to_string
let aproj_to_string = Print.EvalCtx.aproj_to_string
let eproj_to_string = Print.EvalCtx.eproj_to_string
let tvalue_to_string = Print.EvalCtx.tvalue_to_string
let tavalue_to_string = Print.EvalCtx.tavalue_to_string
let tevalue_to_string = Print.EvalCtx.tevalue_to_string
let tepat_to_string = Print.EvalCtx.tepat_to_string
let place_to_string = Print.EvalCtx.place_to_string
let local_to_string = Print.EvalCtx.local_to_string
let operand_to_string = Print.EvalCtx.operand_to_string
let fun_sig_to_string = Print.EvalCtx.fun_sig_to_string
let inst_fun_sig_to_string = Print.EvalCtx.inst_fun_sig_to_string
let ty_to_string = Print.EvalCtx.ty_to_string
let constant_expr_to_string = Print.EvalCtx.constant_expr_to_string
let unop_to_string = Print.EvalCtx.unop_to_string
let binop_to_string = Print.binop_to_string
let generic_args_to_string = Print.EvalCtx.generic_args_to_string
let trait_ref_to_string = Print.EvalCtx.trait_ref_to_string
let trait_impl_ref_to_string = Print.EvalCtx.trait_impl_ref_to_string
let trait_decl_ref_to_string = Print.EvalCtx.trait_decl_ref_to_string

(** Check that a type is supported.

    For now, we support types which do not contain nested mutable borrows. *)
let check_ty_is_supported file line (span : Meta.span) (ctx : eval_ctx)
    (ty : ty) : unit =
  Errors.cassert file line span
    (TypesUtils.ty_is_supported (Some span) ctx.type_ctx.type_infos ty)
    ("Unsupported use of borrows found in type:\n" ^ ty_to_string ctx ty)

let fn_ptr_to_string (ctx : eval_ctx) (fn_ptr : fn_ptr) : string =
  let env = Print.Contexts.eval_ctx_to_fmt_env ctx in
  Print.fn_ptr_to_string env fn_ptr

let trait_decl_ref_region_binder_to_string =
  Print.EvalCtx.trait_decl_ref_region_binder_to_string

let fn_ptr_kind_to_string = Print.EvalCtx.fn_ptr_kind_to_string
let fun_decl_to_string = Print.EvalCtx.fun_decl_to_string
let call_to_string = Print.EvalCtx.call_to_string

let trait_impl_to_string ctx =
  Print.EvalCtx.trait_impl_to_string
    { ctx with type_vars = []; const_generic_vars = [] }

let block_to_string_with_tab ctx = Print.EvalCtx.block_to_string ctx "  " "  "
let statement_to_string ctx = Print.EvalCtx.statement_to_string ctx "" "  "

let statement_to_string_with_tab ctx =
  Print.EvalCtx.statement_to_string ctx "  " "  "

let env_elem_to_string span ctx =
  Print.EvalCtx.env_elem_to_string ~span:(Some span) ctx "" "  "

let env_to_string span ctx ?(filter = true) env =
  eval_ctx_to_string ~span:(Some span) { ctx with env } ~filter

let abs_to_string span ?(with_ended = false) ctx =
  Print.EvalCtx.abs_to_string ~span:(Some span) ~with_ended ctx "" "  "

let abs_cont_to_string span ?(with_ended = true) ?(indent = "")
    ?(indent_incr = "  ") ctx =
  Print.EvalCtx.abs_cont_to_string ~span:(Some span) ~with_ended ctx indent
    indent_incr

let same_symbolic_id (sv0 : symbolic_value) (sv1 : symbolic_value) : bool =
  sv0.sv_id = sv1.sv_id

let mk_var (index : LocalId.id) (name : string option) (local_ty : ty)
    (span : Meta.span) : local =
  {
    index;
    name;
    local_ty;
    span;
    is_mutable = true;
    borrowck_constraints = [];
    drop_flag_for = None;
  }

(** Small helper - TODO: move *)
let mk_place_from_var_id (ctx : eval_ctx) (span : Meta.span)
    (var_id : LocalId.id) : place =
  let _, typed_val = env_lookup_var span ctx.env var_id in
  { kind = PlaceLocal var_id; ty = typed_val.ty }

(** Create a fresh symbolic value *)
let mk_fresh_symbolic_value_opt_span (span : Meta.span option)
    fresh_symbolic_value_id (ty : ty) : symbolic_value =
  (* Sanity check *)
  [%sanity_check_opt_span] span (ty_is_rty ty);
  let sv_id = fresh_symbolic_value_id () in
  let svalue = { sv_id; sv_ty = ty } in
  svalue

let mk_fresh_symbolic_value span (ctx : eval_ctx) =
  mk_fresh_symbolic_value_opt_span (Some span) ctx.fresh_symbolic_value_id

let mk_fresh_symbolic_value_from_no_regions_ty (span : Meta.span) ctx (ty : ty)
    : symbolic_value =
  [%sanity_check] span (ty_no_regions ty);
  mk_fresh_symbolic_value span ctx ty

(** Create a fresh symbolic value *)
let mk_fresh_symbolic_tvalue_opt_span (span : Meta.span option) ctx (rty : ty) :
    tvalue =
  [%sanity_check_opt_span] span (ty_is_rty rty);
  let ty = Substitute.erase_regions rty in
  (* Generate the fresh a symbolic value *)
  let value = mk_fresh_symbolic_value_opt_span span ctx rty in
  let value = VSymbolic value in
  { value; ty }

let mk_fresh_symbolic_tvalue span ctx =
  mk_fresh_symbolic_tvalue_opt_span (Some span) ctx.fresh_symbolic_value_id

let mk_fresh_symbolic_tvalue_from_no_regions_ty (span : Meta.span) ctx (ty : ty)
    : tvalue =
  [%sanity_check] span (ty_no_regions ty);
  mk_fresh_symbolic_tvalue span ctx ty

let symbolic_tvalue_get_id file line (span : Meta.span) (v : tvalue) =
  match v.value with
  | VSymbolic v -> v.sv_id
  | _ -> Errors.internal_error file line span

let get_symbolic_tvalue (span : Meta.span) (v : tvalue) : symbolic_value =
  match v.value with
  | VSymbolic v -> v
  | _ -> [%internal_error] span

(** Helper to introduce a shared borrow to a value which lives as long as the
    static region (for instance, when evaluating a reference to a global, or a
    string literal).

    Given a value [v] and its type with regions [rty], generate a fresh borrow
    id [l], push a fresh region abstraction owning the static region and
    containing a shared loan [SL l v] to the context, and output the shared
    borrow [SB l].

    Remark: as the region abstraction owns the static region, we can not end it
    unless it becomes empty (i.e., if the shared borrows to [l] disappear from
    the context) or we are synthesizing the backward function for the static
    region (see [Contexts.abs_is_endable]). *)
let push_value_to_static_shared_loan (span : Meta.span) (ctx : eval_ctx)
    (v : tvalue) (rty : rty) : eval_ctx * tvalue =
  [%sanity_check] span (Substitute.erase_regions rty = v.ty);
  let bid = ctx.fresh_borrow_id () in
  let sid = ctx.fresh_shared_borrow_id () in
  (* Create the region abstraction *)
  let loan : tavalue =
    let child = mk_aignored span rty None in
    {
      value = ALoan (ASharedLoan (PNone, bid, v, child));
      ty = TRef (RStatic, rty, RShared);
    }
  in
  (* The abstraction doesn't have any computational content *)
  let cont : abs_cont =
    {
      output = Some (mk_etuple ~borrow_proj:true []);
      input = Some (mk_etuple ~borrow_proj:false []);
    }
  in
  let abs : abs =
    {
      abs_id = ctx.fresh_abs_id ();
      kind = Static;
      can_end = true;
      parents = AbsId.Set.empty;
      regions = { owned = RegionSet.singleton RStatic };
      ended_subabs = AbsLevelSet.empty;
      avalues = [ loan ];
      cont = Some cont;
    }
  in
  let ctx = { ctx with env = EAbs abs :: ctx.env } in
  (* Create the shared borrow *)
  let borrow : tvalue =
    {
      value = VBorrow (VSharedBorrow (bid, sid));
      ty = TRef (RErased, v.ty, RShared);
    }
  in
  (ctx, borrow)

(** Mutably borrow an array without elements from the static region.

    This is what [&mut []] stands for: Rust makes it a constant, and gives a
    reference which can live forever. Nothing can change an array without
    elements, so the value which is given back when the borrow ends carries no
    information, and the abstraction has no computational content. *)
let push_empty_array_to_static_mut_loan (span : Meta.span) (ctx : eval_ctx)
    (v : tvalue) (rty : rty) : eval_ctx * tvalue =
  [%sanity_check] span (Substitute.erase_regions rty = v.ty);
  let bid = ctx.fresh_borrow_id () in
  let loan : tavalue =
    let child = mk_aignored span rty None in
    {
      value = ALoan (AMutLoan (PNone, bid, child));
      ty = TRef (RStatic, rty, RMut);
    }
  in
  let cont : abs_cont =
    {
      output = Some (mk_etuple ~borrow_proj:true []);
      input = Some (mk_etuple ~borrow_proj:false []);
    }
  in
  let abs : abs =
    {
      abs_id = ctx.fresh_abs_id ();
      kind = Static;
      can_end = true;
      parents = AbsId.Set.empty;
      regions = { owned = RegionSet.singleton RStatic };
      ended_subabs = AbsLevelSet.empty;
      avalues = [ loan ];
      cont = Some cont;
    }
  in
  let ctx = { ctx with env = EAbs abs :: ctx.env } in
  let borrow : tvalue =
    { value = VBorrow (VMutBorrow (bid, v)); ty = TRef (RErased, v.ty, RMut) }
  in
  (ctx, borrow)

(** Whether this is the type of an array without elements. *)
let ty_is_empty_array (ty : ty) : bool =
  match ty with
  | TArray (_, { kind = CInteger (UnsignedInteger (Usize, n)); _ }, _) ->
      Z.equal n Z.zero
  | _ -> false

(** Compute the locals which stand for promoted constant arrays which the
    function may return a reference to. Ex.:

    {[
      fn f() -> &'static [u8] { b"ab" }
    ]}

    With evaluated constants, Charon outputs:
    {[
      tmp := [97, 98];
      ret := &tmp;
      storage_dead(tmp);
      return
    ]}

    Interpreting [tmp] as an ordinary local would end the borrow before the
    function returns it. As the array is made of literals, reading a copy which
    lives forever is equivalent.

    We only select unnamed locals which are assigned nothing but arrays of
    constants which don't themselves contain references, and only if a reference
    to them can flow into the return value: static borrows can't be ended, so we
    do not want to introduce them for temporaries. The analysis of the flow is
    syntactic, and ignores the projections and the lifetimes: it may select too
    many locals.

    For an array without elements we also follow the mutable references. We also
    look for references in the fields of structures and enumerations, as in
    [struct Name { bytes: &'static [u8] }], and follow what is written through a
    mutable reference, as in [names.push(b"ab")], also if the caller gave us
    that reference. *)
let compute_promoted_locals (type_decls : type_decl TypeDecls.t) (f : fun_decl)
    : LocalId.Set.t =
  match f.body with
  | StructuredBody body ->
      let exception Found in
      let has_ref ~(any : bool) (ty : ty) =
        let visited = ref TypeDeclId.TreeSet.empty in
        let visitor =
          object (self)
            inherit [_] iter_ty as super

            method! visit_type_decl_ref env (r : type_decl_ref) =
              super#visit_type_decl_ref env r;
              if r.builtin = None && not (TypeDeclId.TreeSet.mem r.id !visited)
              then begin
                visited := TypeDeclId.TreeSet.add r.id !visited;
                match TypeDecls.find_opt r.id type_decls with
                | Some { kind = Struct fields; _ } ->
                    List.iter
                      (fun (f : field) -> self#visit_ty env f.field_ty)
                      fields
                | Some { kind = Enum variants; _ } ->
                    List.iter
                      (fun (v : variant) ->
                        List.iter
                          (fun (f : field) -> self#visit_ty env f.field_ty)
                          v.fields)
                      variants
                | _ -> ()
              end

            method! visit_TRef env r ty kind =
              if any || kind = RShared then raise Found
              else super#visit_TRef env r ty kind
          end
        in
        try
          visitor#visit_ty () ty;
          false
        with Found -> true
      in
      let find_locals visit =
        let ids = ref LocalId.Set.empty in
        let visitor =
          object
            inherit [_] iter_statement
            method! visit_local_id _ id = ids := LocalId.Set.add id !ids
          end
        in
        visit visitor;
        !ids
      in
      (* The constant arrays *)
      let locals =
        List.fold_left
          (fun m (l : local) -> LocalId.Map.add l.index l m)
          LocalId.Map.empty body.locals.locals
      in
      let find id = LocalId.Map.find_opt id locals in
      let is_array id =
        match find id with
        | Some { name = None; local_ty = TArray (ty, _, _); _ } ->
            TypesUtils.ty_no_regions ty
        | _ -> false
      in
      let constant = function
        | Constant _ -> true
        | _ -> false
      in
      let arrays = ref LocalId.Set.empty in
      let others = ref LocalId.Set.empty in
      (* The flow, from the destinations to the sources *)
      let flow = ref [] in
      let add_flow dest sources = flow := (dest, sources) :: !flow in
      let rec base (p : place) =
        match p.kind with
        | PlaceLocal id -> Some id
        | PlaceProjection (p, _) -> base p
        | PlaceGlobal _ -> None
      in
      let visitor =
        object
          inherit [_] iter_statement as super

          method! visit_Assign env p rv =
            (match (p.kind, rv) with
            | PlaceLocal id, Aggregate (AggregatedArray _, fields)
              when is_array id && List.for_all constant fields ->
                arrays := LocalId.Set.add id !arrays
            | _ ->
                Option.iter
                  (fun id ->
                    others := LocalId.Set.add id !others;
                    add_flow id (find_locals (fun v -> v#visit_rvalue () rv)))
                  (base p));
            (* What we write to a mutable borrow ends up in the borrowed place *)
            (match rv with
            | RvRef (src, (BMut | BTwoPhaseMut | BUniqueImmutable), _) ->
                Option.iter
                  (fun id ->
                    Option.iter
                      (fun dest -> add_flow id (LocalId.Set.singleton dest))
                      (base p))
                  (base src)
            | _ -> ());
            super#visit_Assign env p rv

          method! visit_Call env call dest unwind =
            let args =
              find_locals (fun v -> List.iter (v#visit_operand ()) call.args)
            in
            Option.iter
              (fun id ->
                others := LocalId.Set.add id !others;
                add_flow id args)
              (base dest);
            (* The function can store its arguments, as [Vec::push] does *)
            List.iter
              (function
                | Move ({ ty = TRef (_, _, RMut); _ } as p) ->
                    Option.iter (fun id -> add_flow id args) (base p)
                | _ -> ())
              call.args;
            super#visit_Call env call dest unwind
        end
      in
      visitor#visit_block () body.body;
      let arrays = LocalId.Set.diff !arrays !others in
      if LocalId.Set.is_empty arrays then arrays
      else
        let rec reach ~any seen =
          let step =
            List.fold_left
              (fun seen (dest, sources) ->
                if LocalId.Set.mem dest seen then
                  LocalId.Set.union seen
                    (LocalId.Set.filter
                       (fun id ->
                         LocalId.Set.mem id arrays
                         ||
                         match find id with
                         | Some l -> has_ref ~any l.local_ty
                         | None -> false)
                       sources)
                else seen)
              seen !flow
          in
          if LocalId.Set.equal step seen then seen else reach ~any step
        in
        (* The caller sees the return value and what the function writes through
           its inputs *)
        let from_return ~any arrays =
          let is_seen (l : local) =
            if l.index = LocalId.zero then has_ref ~any l.local_ty
            else
              LocalId.to_int l.index <= body.locals.arg_count
              &&
              match l.local_ty with
              | TRef (_, ty, RMut) -> has_ref ~any ty
              | _ -> false
          in
          let seen =
            List.filter is_seen body.locals.locals
            |> List.map (fun (l : local) -> l.index)
            |> LocalId.Set.of_list
          in
          LocalId.Set.inter arrays (reach ~any seen)
        in
        let is_empty id =
          match find id with
          | Some l -> ty_is_empty_array l.local_ty
          | None -> false
        in
        LocalId.Set.union
          (from_return ~any:false arrays)
          (from_return ~any:true (LocalId.Set.filter is_empty arrays))
  | _ -> LocalId.Set.empty

(** Create a loans projector value from a symbolic value.

    Checks if the projector will actually project some regions. If not, returns
    {!Values.AIgnored} ([_]). *)
let mk_aproj_loans_value_from_symbolic_value
    (type_infos : TypesAnalysis.type_infos) (proj_regions : region_set)
    (svalue : symbolic_value) (proj_ty : ty) : tavalue =
  if ty_has_regions_in_set type_infos proj_regions proj_ty then
    let av =
      ASymbolic
        ( PNone,
          AProjLoans
            {
              proj = { sv_id = svalue.sv_id; proj_ty };
              consumed = [];
              borrows = [];
            } )
    in
    let av : tavalue = { value = av; ty = svalue.sv_ty } in
    av
  else
    {
      value = AIgnored (Some (mk_tvalue_from_symbolic_value svalue));
      ty = svalue.sv_ty;
    }

let mk_eproj_loans_value_from_symbolic_value env
    (type_infos : TypesAnalysis.type_infos) (proj_regions : region_set)
    (svalue : symbolic_value) (proj_ty : ty) : tevalue =
  if ty_has_mut_borrow_for_region_in_set type_infos proj_regions proj_ty then
    let av =
      ESymbolic
        ( PNone,
          EProjLoans
            {
              proj = { sv_id = svalue.sv_id; proj_ty };
              consumed = [];
              borrows = [];
            } )
    in
    let av : tevalue = { value = av; ty = svalue.sv_ty } in
    av
  else
    {
      value = EIgnored (Some (env, mk_tvalue_from_symbolic_value svalue));
      ty = svalue.sv_ty;
    }

(** Given a fresh symbolic value [sv] (typically introduced for the value of a
    global), if its type contains borrows living in the static region (for
    instance because it is an ADT with fields of type [&'static T]), push a
    fresh region abstraction owning the static region and containing a loan
    projector over [sv].

    This is similar to what we do for the input values of a function: this way,
    when we expand [sv] we can introduce the loans corresponding to the static
    shared borrows it contains (otherwise those borrows would be dangling).

    We only support shared static borrows.

    @param region the region of the abstraction, if it is not the static one *)
let push_static_loans_proj_for_symbolic_value ?(region = RStatic)
    (span : Meta.span)
    (ctx : eval_ctx) (sv : symbolic_value) : eval_ctx =
  let type_infos = ctx.type_ctx.type_infos in
  let static_regions = RegionSet.singleton region in
  if not (ty_has_regions_in_set type_infos static_regions sv.sv_ty) then ctx
  else begin
    [%cassert] span
      (not
         (ty_has_mut_borrow_for_region_in_set type_infos static_regions sv.sv_ty))
      "Unimplemented: constants and globals whose value contains mutable \
       borrows with the 'static lifetime (only shared 'static borrows are \
       supported)";
    let loan_proj =
      mk_aproj_loans_value_from_symbolic_value type_infos static_regions sv
        sv.sv_ty
    in
    (* The abstraction doesn't have any computational content *)
    let cont : abs_cont =
      {
        output = Some (mk_etuple ~borrow_proj:true []);
        input = Some (mk_etuple ~borrow_proj:false []);
      }
    in
    let abs : abs =
      {
        abs_id = ctx.fresh_abs_id ();
        kind = Static;
        can_end = true;
        parents = AbsId.Set.empty;
        regions = { owned = static_regions };
        ended_subabs = AbsLevelSet.empty;
        avalues = [ loan_proj ];
        cont = Some cont;
      }
    in
    { ctx with env = EAbs abs :: ctx.env }
  end

(** Create a borrows projector from a symbolic value *)
let mk_aproj_borrows_from_symbolic_value (span : Meta.span)
    (type_infos : TypesAnalysis.type_infos) (proj_regions : region_set)
    (svalue : symbolic_value) (proj_ty : ty) : aproj =
  [%sanity_check] span (ty_is_rty proj_ty);
  if ty_has_regions_in_set type_infos proj_regions proj_ty then
    AProjBorrows { proj = { sv_id = svalue.sv_id; proj_ty }; loans = [] }
  else AEmpty

let mk_eproj_borrows_from_symbolic_value (span : Meta.span)
    (type_infos : TypesAnalysis.type_infos) (proj_regions : region_set)
    (svalue : symbolic_value) (proj_ty : ty) : eproj =
  [%sanity_check] span (ty_is_rty proj_ty);
  if ty_has_regions_in_set type_infos proj_regions proj_ty then
    EProjBorrows { proj = { sv_id = svalue.sv_id; proj_ty }; loans = [] }
  else EEmpty

(** TODO: move *)
let borrow_is_asb (bid : SharedBorrowId.id) (asb : abstract_shared_borrow) :
    bool =
  match asb with
  | AsbBorrow (_, bid') -> bid' = bid
  | AsbProjReborrows _ -> false

(** TODO: move *)
let borrow_in_asb (bid : SharedBorrowId.id) (asb : abstract_shared_borrows) :
    bool =
  List.exists (borrow_is_asb bid) asb

(** TODO: move *)
let remove_borrow_from_asb (span : Meta.span) (bid : SharedBorrowId.id)
    (asb : abstract_shared_borrows) : abstract_shared_borrows =
  let removed = ref 0 in
  let asb =
    List.filter
      (fun asb ->
        if not (borrow_is_asb bid asb) then true
        else (
          removed := !removed + 1;
          false))
      asb
  in
  [%sanity_check] span (!removed = 1);
  asb

(** We sometimes need to return a value whose type may vary depending on whether
    we find it in a "concrete" value or an abstraction (ex.: loan contents when
    we perform environment lookups by using borrow ids)

    TODO: change the name "abstract" *)
type ('a, 'b) concrete_or_abs = Concrete of 'a | Abstract of 'b
[@@deriving show]

(** Generic loan content: concrete or abstract *)
type g_loan_content = (loan_content, aloan_content) concrete_or_abs
[@@deriving show]

(** Generic borrow content: concrete or abstract *)
type g_borrow_content = (borrow_content, aborrow_content) concrete_or_abs
[@@deriving show]

type abs_or_var_id =
  | AbsId of AbsId.id
  | LocalId of LocalId.id
  | DummyVarId of DummyVarId.id

(** Utility exception *)
exception FoundBorrowContent of borrow_content

(** Utility exception *)
exception FoundLoanContent of loan_content

(** Utility exception *)
exception FoundABorrowContent of aborrow_content

(** Utility exception *)
exception FoundGBorrowContent of g_borrow_content

(** Utility exception *)
exception FoundGLoanContent of g_loan_content

(** Utility exception *)
exception FoundEBorrowContent of eborrow_content

(** Utility exception *)
exception FoundAProjBorrows of aproj_borrows

(** Utility exception *)
exception FoundSymbolicProjBorrows of symbolic_proj

(** Utility exception *)
exception FoundSymbolicProjLoans of symbolic_proj

(** Utility exception *)
exception FoundAProjLoans of aproj_loans

exception FoundAbsProj of abs_id * symbolic_value_id

let symbolic_value_id_in_ctx (sv_id : SymbolicValueId.id) (ctx : eval_ctx) :
    bool =
  let obj =
    object
      inherit [_] iter_eval_ctx as super
      method! visit_ty _ _ = ()

      method! visit_VSymbolic _ sv =
        if sv.sv_id = sv_id then raise Found else ()

      method! visit_aproj env aproj =
        (match aproj with
        | AProjLoans { proj; _ } | AProjBorrows { proj; _ } ->
            if proj.sv_id = sv_id then raise Found else ()
        | AEndedProjLoans _ | AEndedProjBorrows _ | AEmpty -> ());
        super#visit_aproj env aproj

      method! visit_abstract_shared_borrows _ asb =
        let visit (asb : abstract_shared_borrow) : unit =
          match asb with
          | AsbBorrow _ -> ()
          | AsbProjReborrows proj ->
              if proj.sv_id = sv_id then raise Found else ()
        in
        List.iter visit asb
    end
  in
  (* We use exceptions *)
  try
    obj#visit_eval_ctx () ctx;
    false
  with Found -> true

(** Check that a symbolic value doesn't contain ended regions.

    Note that we don't check that the set of ended regions is empty: we check
    that the set of ended regions doesn't intersect the set of regions used in
    the type (this is more general). *)
let symbolic_value_has_ended_regions (ended_regions : RegionId.Set.t)
    (s : symbolic_value) : bool =
  let regions = ty_regions s.sv_ty in
  not (RegionId.Set.disjoint regions ended_regions)

let region_is_owned (abs : abs) (r : region) : bool =
  match r with
  | (RVar (Free _) | RStatic) as r' -> RegionSet.mem r' abs.regions.owned
  | _ -> false

(** Pick a region owned by an abstraction (we use this when we need to introduce
    types for values inserted in the abstraction, and the choice of the region
    doesn't matter).

    We pick in priority the smallest region variable. *)
let abs_pick_region (span : Meta.span) (abs : abs) : region =
  match
    RegionId.Set.min_elt_opt (region_set_get_region_ids abs.regions.owned)
  with
  | Some rid -> RVar (Free rid)
  | None -> [%silent_unwrap] span (RegionSet.choose_opt abs.regions.owned)

let bottom_in_value_visitor (ended_regions : RegionId.Set.t) =
  object
    inherit [_] iter_tvalue
    method! visit_ty _ _ = ()
    method! visit_VBottom _ = raise Found

    method! visit_symbolic_value _ s =
      if symbolic_value_has_ended_regions ended_regions s then raise Found
      else ()
  end

(** Check if a {!type:Values.value} contains [⊥].

    Note that this function is very general: it also checks wether symbolic
    values contain already ended regions. *)
let bottom_in_value (ended_regions : RegionId.Set.t) (v : tvalue) : bool =
  let obj = bottom_in_value_visitor ended_regions in
  (* We use exceptions *)
  try
    obj#visit_tvalue () v;
    false
  with Found -> true

let bottom_in_adt_value (ended_regions : RegionId.Set.t) (v : adt_value) : bool
    =
  let obj = bottom_in_value_visitor ended_regions in
  (* We use exceptions *)
  try
    obj#visit_adt_value () v;
    false
  with Found -> true

let tvalue_has_bottom (ctx : eval_ctx) (v : tvalue) : bool =
  bottom_in_value ctx.ended_regions v

let value_has_ret_symbolic_value_with_borrow_under_mut span (ctx : eval_ctx)
    (v : tvalue) : bool =
  let obj =
    object
      inherit [_] iter_tvalue
      method! visit_ty _ _ = ()

      method! visit_symbolic_value _ s =
        if ty_has_borrow_under_mut span ctx.type_ctx.type_infos s.sv_ty then
          raise Found
        else ()
    end
  in
  (* We use exceptions *)
  try
    obj#visit_tvalue () v;
    false
  with Found -> true

(** Return the place used in an rvalue, if that makes sense. This is used to
    compute span-data, to find pretty names. *)
let rvalue_get_place (rv : rvalue) : place option =
  match rv with
  | Use ((Copy (p, _) | Read p | Move p), _) -> Some p
  | Use (Constant _, _) -> None
  | RvRef (p, _, _) | RawPtr (p, _, _) -> Some p
  | NullaryOp _
  | UnaryOp _
  | BinaryOp _
  | Discriminant _
  | Aggregate _
  | Repeat _ -> None

(** See {!ValuesUtils.symbolic_value_has_borrows} *)
let symbolic_value_has_borrows span (ctx : eval_ctx) (sv : symbolic_value) :
    bool =
  ValuesUtils.symbolic_value_has_borrows span ctx.type_ctx.type_infos sv

(** See {!ValuesUtils.value_has_borrows}. *)
let value_has_borrows span (ctx : eval_ctx) (v : value) : bool =
  ValuesUtils.value_has_borrows span ctx.type_ctx.type_infos v

(** See {!ValuesUtils.value_has_mut_borrows}. *)
let value_has_mut_borrows span (ctx : eval_ctx) (v : value) : bool =
  ValuesUtils.value_has_mut_borrows span ctx.type_ctx.type_infos v

(** See {!ValuesUtils.value_has_borrows}. *)
let tvalue_has_borrows span (ctx : eval_ctx) (v : tvalue) : bool =
  ValuesUtils.value_has_borrows span ctx.type_ctx.type_infos v.value

(** See {!ValuesUtils.value_has_loans_or_borrows}. *)
let value_has_loans_or_borrows span (ctx : eval_ctx) (v : value) : bool =
  ValuesUtils.value_has_loans_or_borrows span ctx.type_ctx.type_infos v

(** See {!ValuesUtils.value_has_loans_or_borrows}. *)
let tvalue_has_loans_or_borrows span (ctx : eval_ctx) (v : tvalue) : bool =
  ValuesUtils.value_has_loans_or_borrows span ctx.type_ctx.type_infos v.value

(** See {!ValuesUtils.value_has_loans}. *)
let value_has_loans (v : value) : bool = ValuesUtils.value_has_loans v

(** See {!ValuesUtils.value_has_loans}. *)
let tvalue_has_loans (v : tvalue) : bool = ValuesUtils.value_has_loans v.value

(** See {!ValuesUtils.value_has_outer_loans}. *)
let value_has_outer_loans (v : value) : bool =
  ValuesUtils.value_has_outer_loans v

(** See {!ValuesUtils.value_has_outer_loans}. *)
let tvalue_has_outer_loans (v : tvalue) : bool =
  ValuesUtils.value_has_outer_loans v.value

(** See {!ValuesUtils.value_has_mutable_loans}. *)
let value_has_mutable_loans (v : value) : bool =
  ValuesUtils.value_has_mutable_loans v

(** See {!ValuesUtils.value_has_mutable_loans}. *)
let tvalue_has_mutable_loans (v : tvalue) : bool =
  ValuesUtils.value_has_mutable_loans v.value

(** See {!ValuesUtils.value_has_shared_loans}. *)
let value_has_shared_loans (v : value) : bool =
  ValuesUtils.value_has_shared_loans v

(** See {!ValuesUtils.value_has_shared_loans}. *)
let tvalue_has_shared_loans (v : tvalue) : bool =
  ValuesUtils.value_has_shared_loans v.value

(** The borrow id of shared borrows doesn't uniquely identify shared borrows:
    when we need to uniquely identify a borrow, we use the borrow id for mutable
    borrows, and the shared borrow id for shared borrow (once again, the shared
    borrow id is just an implementation detail, it doesn't have any impact on
    the semantics). *)
type unique_borrow_id =
  | UMut of borrow_id
  | UShared of (borrow_id * shared_borrow_id)
      (** The borrow id is not necessary but we keep it for formatting purposes.
          Note that we use UShared both for shared borrows and **reserved**
          borrows. *)
[@@deriving show, ord]

let unique_borrow_id_to_string (uid : unique_borrow_id) : string =
  match uid with
  | UMut id -> "MB@" ^ BorrowId.to_string id
  | UShared (id, sid) ->
      "SB@" ^ BorrowId.to_string id ^ "(^" ^ SharedBorrowId.to_string sid ^ ")"

module UniqueBorrowIdOrderedType :
  Collections.OrderedType with type t = unique_borrow_id = struct
  type t = unique_borrow_id

  let compare = compare_unique_borrow_id
  let to_string = unique_borrow_id_to_string
  let pp_t = pp_unique_borrow_id
  let show_t = show_unique_borrow_id
end

module UniqueBorrowIdMap = Collections.MakeMap (UniqueBorrowIdOrderedType)
module UniqueBorrowIdSet = Collections.MakeSet (UniqueBorrowIdOrderedType)

type unique_borrow_id_set = UniqueBorrowIdSet.t [@@deriving show, ord]

(** See {!compute_tvalue_ids}, {!compute_context_ids}, etc. *)
type ids_sets = {
  aids : AbsId.Set.t;
  blids : BorrowId.Set.t;  (** All the borrow/loan ids *)
  borrow_ids : BorrowId.Set.t;  (** Only the borrow ids *)
  unique_borrow_ids : UniqueBorrowIdSet.t;
      (** Only the borrow ids, where shared borrows are uniquely identified *)
  non_unique_shared_borrow_ids : BorrowId.Set.t;
  shared_borrow_ids : SharedBorrowId.Set.t;
  loan_ids : BorrowId.Set.t;  (** Only the loan ids *)
  shared_loans_to_values : tvalue BorrowId.Map.t;
  dids : DummyVarId.Set.t;
  rids : RegionId.Set.t;
      (** This should only contain **free** region ids (note that we have to be
          careful because we use the same index type for bound regions and free
          regions - see the implementation of [compute_ids] below) *)
  sids : SymbolicValueId.Set.t;
}
[@@deriving show]

let empty_ids_sets : ids_sets =
  let empty = BorrowId.Set.empty in
  {
    aids = AbsId.Set.empty;
    blids = empty;
    borrow_ids = empty;
    unique_borrow_ids = UniqueBorrowIdSet.empty;
    shared_borrow_ids = SharedBorrowId.Set.empty;
    non_unique_shared_borrow_ids = BorrowId.Set.empty;
    shared_loans_to_values = BorrowId.Map.empty;
    loan_ids = empty;
    dids = DummyVarId.Set.empty;
    rids = RegionId.Set.empty;
    sids = SymbolicValueId.Set.empty;
  }

let ids_sets_inter (ids0 : ids_sets) (ids1 : ids_sets) : ids_sets =
  let aids = AbsId.Set.inter ids0.aids ids1.aids in
  let blids = BorrowId.Set.inter ids0.blids ids1.blids in
  let borrow_ids = BorrowId.Set.inter ids0.borrow_ids ids1.borrow_ids in
  let unique_borrow_ids =
    UniqueBorrowIdSet.inter ids0.unique_borrow_ids ids1.unique_borrow_ids
  in
  let non_unique_shared_borrow_ids =
    BorrowId.Set.inter ids0.non_unique_shared_borrow_ids
      ids1.non_unique_shared_borrow_ids
  in
  let shared_borrow_ids =
    SharedBorrowId.Set.inter ids0.shared_borrow_ids ids1.shared_borrow_ids
  in
  let loan_ids = BorrowId.Set.inter ids0.loan_ids ids1.loan_ids in
  let shared_loans_to_values = BorrowId.Map.empty in
  let dids = DummyVarId.Set.inter ids0.dids ids1.dids in
  let rids = RegionId.Set.inter ids0.rids ids1.rids in
  let sids = SymbolicValueId.Set.inter ids0.sids ids1.sids in
  {
    aids;
    blids;
    borrow_ids;
    unique_borrow_ids;
    non_unique_shared_borrow_ids;
    shared_borrow_ids;
    loan_ids;
    shared_loans_to_values;
    dids;
    rids;
    sids;
  }

(** See {!compute_tvalue_ids}, {!compute_context_ids}, etc.

    TODO: there misses information. *)
type ids_to_values = { sids_to_values : symbolic_value SymbolicValueId.Map.t }

(** If [regions] is false, we don't explore the types, and don't return region
    ids. This is much faster. *)
let compute_ids ?(regions = true) () =
  let blids = ref BorrowId.Set.empty in
  let borrow_ids = ref BorrowId.Set.empty in
  let unique_borrow_ids = ref UniqueBorrowIdSet.empty in
  let shared_borrow_ids = ref SharedBorrowId.Set.empty in
  let non_unique_shared_borrow_ids = ref BorrowId.Set.empty in
  let loan_ids = ref BorrowId.Set.empty in
  let shared_loans_to_values = ref BorrowId.Map.empty in
  let aids = ref AbsId.Set.empty in
  let dids = ref DummyVarId.Set.empty in
  let rids = ref RegionId.Set.empty in
  let sids = ref SymbolicValueId.Set.empty in
  let sids_to_values = ref SymbolicValueId.Map.empty in

  let get_ids () =
    {
      aids = !aids;
      blids = !blids;
      borrow_ids = !borrow_ids;
      unique_borrow_ids = !unique_borrow_ids;
      shared_borrow_ids = !shared_borrow_ids;
      non_unique_shared_borrow_ids = !non_unique_shared_borrow_ids;
      loan_ids = !loan_ids;
      shared_loans_to_values = !shared_loans_to_values;
      dids = !dids;
      rids = !rids;
      sids = !sids;
    }
  in
  let get_ids_to_values () = { sids_to_values = !sids_to_values } in
  let add_shared_borrow bid (sid : shared_borrow_id) =
    blids := BorrowId.Set.add bid !blids;
    borrow_ids := BorrowId.Set.add bid !borrow_ids;
    unique_borrow_ids :=
      UniqueBorrowIdSet.add (UShared (bid, sid)) !unique_borrow_ids;
    shared_borrow_ids := SharedBorrowId.Set.add sid !shared_borrow_ids;
    non_unique_shared_borrow_ids :=
      BorrowId.Set.add bid !non_unique_shared_borrow_ids
  in
  let obj =
    object
      inherit [_] iter_eval_ctx as super
      method! visit_dummy_var_id _ did = dids := DummyVarId.Set.add did !dids

      method! visit_shared_borrow_id _ _ =
        (* Make sure we don't miss any *)
        [%internal_error_opt_span] None

      method! visit_borrow_id _ id =
        blids := BorrowId.Set.add id !blids;
        borrow_ids := BorrowId.Set.add id !borrow_ids;
        (* All the shared borrows should be caught elsewhere: if we are here, it must be a mutable borrows *)
        unique_borrow_ids := UniqueBorrowIdSet.add (UMut id) !unique_borrow_ids

      method! visit_loan_id _ id =
        blids := BorrowId.Set.add id !blids;
        loan_ids := BorrowId.Set.add id !loan_ids

      method! visit_VSharedLoan env bid sv =
        shared_loans_to_values :=
          BorrowId.Map.add bid sv !shared_loans_to_values;
        super#visit_VSharedLoan env bid sv

      method! visit_ASharedLoan env pm bid sv child =
        shared_loans_to_values :=
          BorrowId.Map.add bid sv !shared_loans_to_values;
        super#visit_ASharedLoan env pm bid sv child

      method! visit_VSharedBorrow _ bid sid = add_shared_borrow bid sid
      method! visit_VReservedMutBorrow _ bid sid = add_shared_borrow bid sid
      method! visit_ASharedBorrow _ _ bid sid = add_shared_borrow bid sid
      method! visit_AsbBorrow _ bid sid = add_shared_borrow bid sid
      method! visit_abs_id _ id = aids := AbsId.Set.add id !aids
      method! visit_region_id _ id = rids := RegionId.Set.add id !rids
      method! visit_ty env ty = if regions then super#visit_ty env ty

      method! visit_symbolic_value env sv =
        sids := SymbolicValueId.Set.add sv.sv_id !sids;
        sids_to_values := SymbolicValueId.Map.add sv.sv_id sv !sids_to_values;
        super#visit_symbolic_value env sv

      method! visit_symbolic_value_id _ id =
        (* TODO: can we get there without going through [visit_symbolic_value] first? *)
        sids := SymbolicValueId.Set.add id !sids
    end
  in
  (obj, get_ids, get_ids_to_values)

(** Compute the sets of ids found in a list of typed values. *)
let compute_tvalues_ids (xl : tvalue list) : ids_sets * ids_to_values =
  let compute, get_ids, get_ids_to_values = compute_ids () in
  List.iter (compute#visit_tvalue ()) xl;
  (get_ids (), get_ids_to_values ())

(** Compute the sets of ids found in a typed value. *)
let compute_tvalue_ids (x : tvalue) : ids_sets * ids_to_values =
  compute_tvalues_ids [ x ]

(** Compute the sets of ids found in a list of abstractions. *)
let compute_absl_ids (xl : abs list) : ids_sets * ids_to_values =
  let compute, get_ids, get_ids_to_values = compute_ids () in
  List.iter (compute#visit_abs ()) xl;
  (get_ids (), get_ids_to_values ())

(** Compute the sets of ids found in an abstraction. *)
let compute_abs_ids (x : abs) : ids_sets * ids_to_values =
  compute_absl_ids [ x ]

(** Compute the sets of ids found in an environment. *)
let compute_env_ids (x : env) : ids_sets * ids_to_values =
  let compute, get_ids, get_ids_to_values = compute_ids () in
  compute#visit_env () x;
  (get_ids (), get_ids_to_values ())

(** Compute the sets of ids found in an environment element. *)
let compute_env_elem_ids (x : env_elem) : ids_sets * ids_to_values =
  compute_env_ids [ x ]

(** Compute the sets of ids found in a list of contexts. *)
let compute_ctxs_ids (ctxl : eval_ctx list) : ids_sets * ids_to_values =
  let compute, get_ids, get_ids_to_values = compute_ids () in
  List.iter (compute#visit_eval_ctx ()) ctxl;
  (get_ids (), get_ids_to_values ())

(** Compute the sets of ids found in a context. *)
let compute_ctx_ids (ctx : eval_ctx) : ids_sets * ids_to_values =
  compute_ctxs_ids [ ctx ]

let last_value_ids : (env * (ids_sets * ids_to_values)) option Domain.DLS.key =
  Domain.DLS.new_key (fun () -> None)

(** Same as {!compute_ctx_ids}, but without the region ids. We often do this
    several times in a row for the same context: remember the last result. *)
let compute_ctx_value_ids (ctx : eval_ctx) : ids_sets * ids_to_values =
  match Domain.DLS.get last_value_ids with
  | Some (env, ids) when env == ctx.env -> ids
  | _ ->
      let compute, get_ids, get_ids_to_values = compute_ids ~regions:false () in
      compute#visit_eval_ctx () ctx;
      let ids = (get_ids (), get_ids_to_values ()) in
      Domain.DLS.set last_value_ids (Some (ctx.env, ids));
      ids

(** Same as the field [shared_loans_to_values] of {!compute_ctx_ids}, without
    the other sets, which take much longer to compute. *)
let compute_ctx_shared_loans (ctx : eval_ctx) : tvalue BorrowId.Map.t =
  let shared_loans = ref BorrowId.Map.empty in
  let visitor =
    object
      inherit [_] iter_eval_ctx as super

      method! visit_VSharedLoan env bid sv =
        shared_loans := BorrowId.Map.add bid sv !shared_loans;
        super#visit_VSharedLoan env bid sv

      method! visit_ASharedLoan env pm bid sv child =
        shared_loans := BorrowId.Map.add bid sv !shared_loans;
        super#visit_ASharedLoan env pm bid sv child

      (* There are no loans in those *)
      method! visit_ty _ _ = ()
      method! visit_symbolic_value _ _ = ()
    end
  in
  visitor#visit_eval_ctx () ctx;
  !shared_loans

let empty_ids_set = fst (compute_ctxs_ids [])

let initialize_eval_ctx (span : Meta.span option) (ctx : decls_ctx)
    (region_groups : region_group_id list) (type_vars : type_param list)
    (const_generic_vars : const_generic_param list) (marked_ids : marked_ids) :
    eval_ctx =
  let _, _, _, fresh_symbolic_value_id =
    SymbolicValueId.fresh_stateful_generator_with_marked
      marked_ids.symbolic_value_ids
  in
  let _, _, _, fresh_borrow_id =
    BorrowId.fresh_stateful_generator_with_marked marked_ids.borrow_ids
  in

  let _, _, _, fresh_shared_borrow_id =
    SharedBorrowId.fresh_stateful_generator_with_marked
      marked_ids.shared_borrow_ids
  in

  let _, _, _, fresh_region_id =
    RegionId.fresh_stateful_generator_with_marked marked_ids.region_ids
  in
  let _, _, _, fresh_abs_id =
    AbsId.fresh_stateful_generator_with_marked marked_ids.abs_ids
  in
  let _, _, _, fresh_abs_fvar_id =
    AbsFVarId.fresh_stateful_generator_with_marked marked_ids.abs_fvar_ids
  in
  let _, _, _, fresh_dummy_var_id =
    DummyVarId.fresh_stateful_generator_with_marked marked_ids.dummy_var_ids
  in
  let _, _, _, fresh_fun_call_id =
    FunCallId.fresh_stateful_generator_with_marked marked_ids.fun_call_ids
  in
  let _, _, _, fresh_loop_id =
    LoopId.fresh_stateful_generator_with_marked marked_ids.loop_ids
  in
  let _, _, _, fresh_meta_id =
    MetaId.fresh_stateful_generator_with_marked marked_ids.meta_ids
  in

  let _, _, _, fresh_symbolic_expr_id =
    SymbolicExprId.fresh_stateful_generator_with_marked
      marked_ids.symbolic_expr_ids
  in

  let const_generic_vars_map =
    ConstGenericVarId.Map.of_list
      (List.map
         (fun (cg : const_generic_param) ->
           let cv =
             mk_fresh_symbolic_tvalue_opt_span span fresh_symbolic_value_id
               cg.ty
           in
           (cg.index, cv))
         const_generic_vars)
  in
  {
    crate = ctx.crate;
    type_ctx = ctx.type_ctx;
    fun_ctx = ctx.fun_ctx;
    region_groups;
    type_vars;
    const_generic_vars;
    const_generic_vars_map;
    env = [ EFrame ];
    ended_regions = RegionId.Set.empty;
    relaxed_joins = false;
    can_end_static = false;
    promoted_locals = LocalId.Set.empty;
    fresh_symbolic_value_id;
    fresh_fun_call_id;
    fresh_dummy_var_id;
    fresh_borrow_id;
    fresh_shared_borrow_id;
    fresh_abs_id;
    fresh_region_id;
    fresh_abs_fvar_id;
    fresh_loop_id;
    fresh_meta_id;
    fresh_symbolic_expr_id;
  }

(** Instantiate a function signature, introducing **fresh** abstraction ids and
    region ids. This is mostly used in preparation of function calls (when
    evaluating in symbolic mode). *)
let instantiate_fun_sig (span : Meta.span option) (ctx : eval_ctx)
    (generic_args : generic_args) (tr_self : trait_ref_kind)
    (sg : bound_fun_sig) : inst_fun_sig =
  [%ldebug
    "- generics: "
    ^ Print.EvalCtx.generic_args_to_string ctx generic_args
    ^ "\n- tr_self: "
    ^ Print.EvalCtx.trait_ref_kind_to_string ctx tr_self
    ^ "\n- sg: " ^ fun_sig_to_string ctx sg];
  (* We simply put everything into a "fake" signature, then call
     [compute_regions_hierarchy_for_sig].

     The important point is that we need to introduce fresh regions for
     the erased regions. When doing so, in order to make sure there are
     no collisions, we also refresh the other regions. *)
  (* Decompose the signature *)
  let {
    item_binder_params = generics;
    item_binder_value = { Types.inputs; output; _ };
  } =
    sg
  in
  (* Introduce the fresh regions *)
  let free_region_map = ref RegionId.Map.empty in
  let body_region_map = ref RegionId.Map.empty in
  let fresh_regions = ref [] in
  let fresh_region_id () =
    let rid = ctx.fresh_region_id () in
    fresh_regions := rid :: !fresh_regions;
    rid
  in
  let get_free_region rid =
    match RegionId.Map.find_opt rid !free_region_map with
    | Some rid -> rid
    | None ->
        let nrid = fresh_region_id () in
        free_region_map := RegionId.Map.add rid nrid !free_region_map;
        nrid
  in
  let get_body_region rid =
    match RegionId.Map.find_opt rid !body_region_map with
    | Some rid -> rid
    | None ->
        let nrid = fresh_region_id () in
        body_region_map := RegionId.Map.add rid nrid !body_region_map;
        nrid
  in
  let visitor =
    object (_self : 'self)
      inherit [_] map_ty

      (* The regions of function types are always erased: see
         {!erase_fn_types_regions} *)
      method! visit_TFnPtr _ x = TFnPtr x
      method! visit_TFnDef _ x = TFnDef x

      method! visit_region_id _ _ =
        [%craise_opt_span] None
          "Region ids should not be visited directly; the visitor should catch \
           cases that contain region ids earlier."

      (* The region ids appearing in [binder_regions] (higher-ranked trait
         bounds, arrow types, etc.) are *binding* occurrences, not uses: leave
         them untouched. The corresponding uses are [RVar (Bound _)], handled
         by [visit_RVar] below. *)
      method! visit_region_param _ rp = rp

      method! visit_RVar _ var =
        match var with
        | Free rid -> RVar (Free (get_free_region rid))
        | Bound _ -> RVar var

      method! visit_RErased _ =
        (* Introduce a fresh region *)
        let nrid = fresh_region_id () in
        RVar (Free nrid)

      method! visit_RBody _ rid = RVar (Free (get_body_region rid))
    end
  in
  let generic_args = visitor#visit_generic_args () generic_args in
  let tr_self = visitor#visit_trait_ref_kind () tr_self in
  let fresh_regions = List.rev !fresh_regions in

  (* Reconstruct the generics *)
  let subst =
    [%add_loc] Substitute.make_subst_from_generics span sg.item_binder_params
      generic_args tr_self
  in

  (* Substitute the inputs and outputs *)
  let open Substitute in
  let inputs = List.map (st_substitute_visitor#visit_ty subst) inputs in
  let output = st_substitute_visitor#visit_ty subst output in

  (* Compute the regions hierarchy *)
  let trait_type_constraints, regions_hierarchy =
    let generics : generic_params =
      let {
        regions = _;
        types = _;
        const_generics = _;
        trait_clauses;
        outlives;
        trait_type_constraints;
      } =
        generics
      in
      let fresh_regions = fresh_regions in
      let fresh_region_vars : region_param list =
        List.map
          (fun index ->
            {
              Types.index;
              name = None;
              variance = VaUnknown;
              mutability = LtUnknown;
              late_bound = false;
            })
          fresh_regions
      in
      let open Substitute in
      let trait_clauses =
        List.map (st_substitute_visitor#visit_trait_param subst) trait_clauses
      in
      let outlives =
        List.map
          (st_substitute_visitor#visit_region_binder
             st_substitute_visitor#visit_outlives_pred subst)
          outlives
      in
      (* For the type variables and const generic variables we simply reuse the
         ones present in the context *)
      {
        regions = fresh_region_vars;
        types = ctx.type_vars;
        const_generics = ctx.const_generic_vars;
        trait_clauses;
        outlives;
        trait_type_constraints;
      }
    in

    let sg =
      {
        item_binder_params = generics;
        item_binder_value = { sg.item_binder_value with inputs; output };
      }
    in
    let regions_hierarchy =
      RegionsHierarchy.compute_regions_hierarchy_for_sig span ctx.crate
        ctx.type_ctx.type_infos sg
    in
    (generics.trait_type_constraints, regions_hierarchy)
  in

  (* The region group of the static region may contain region variables which
     outlive the static region (e.g., ['a : 'static]): we merge those regions
     with the static region, by substituting them with 'static. *)
  let regions_hierarchy, (trait_type_constraints, inputs, output) =
    let static_rids =
      List.fold_left
        (fun rids (rg : region_group) ->
          if List.mem RStatic rg.regions then
            RegionId.Set.union rids
              (region_set_get_region_ids (RegionSet.of_list rg.regions))
          else rids)
        RegionId.Set.empty regions_hierarchy
    in
    if RegionId.Set.is_empty static_rids then
      (regions_hierarchy, (trait_type_constraints, inputs, output))
    else
      let regions_hierarchy =
        List.map
          (fun (rg : region_group) ->
            if List.mem RStatic rg.regions then
              { rg with regions = [ RStatic ] }
            else rg)
          regions_hierarchy
      in
      let visitor =
        object
          inherit [_] map_ty

          method! visit_RVar _ var =
            match var with
            | Free rid when RegionId.Set.mem rid static_rids -> RStatic
            | _ -> RVar var
        end
      in
      let trait_type_constraints =
        List.map
          (visitor#visit_region_binder visitor#visit_trait_type_constraint ())
          trait_type_constraints
      in
      let inputs = List.map (visitor#visit_ty ()) inputs in
      let output = visitor#visit_ty () output in
      (regions_hierarchy, (trait_type_constraints, inputs, output))
  in

  (* Compute the instantiated function signature *)
  (* Generate fresh abstraction ids and create a substitution from region
     group ids to abstraction ids.

     Remark: the region ids used here are fresh (we generated them
     just above).
  *)
  let asubst_map : AbsId.id RegionGroupId.Map.t =
    RegionGroupId.Map.of_list
      (List.map (fun rg -> (rg.id, ctx.fresh_abs_id ())) regions_hierarchy)
  in
  let asubst (rg_id : RegionGroupId.id) : AbsId.id =
    RegionGroupId.Map.find rg_id asubst_map
  in
  let subst_abs_region_group (rg : region_group) : abs_region_group =
    let id = asubst rg.id in
    let parents = List.map asubst rg.parents in
    ({ id; regions = rg.regions; parents } : abs_region_group)
  in
  let abs_regions_hierarchy =
    List.map subst_abs_region_group regions_hierarchy
  in
  {
    regions_hierarchy;
    abs_regions_hierarchy;
    trait_type_constraints;
    inputs;
    output;
  }

let abs_is_empty (abs : abs) : bool =
  let visitor =
    object
      inherit [_] iter_abs as super
      method! visit_ty _ _ = ()

      method! visit_ASymbolic env pm proj =
        (match proj with
        | AProjLoans _ | AProjBorrows _ -> raise Found
        | AEndedProjLoans _ | AEndedProjBorrows _ | AEmpty -> ());
        super#visit_ASymbolic env pm proj

      method! visit_ABorrow env bc =
        (match bc with
        | AMutBorrow _ | ASharedBorrow _ -> raise Found
        | AIgnoredMutBorrow _
        | AEndedMutBorrow _
        | AEndedSharedBorrow
        | AEndedIgnoredMutBorrow _
        | AProjSharedBorrow _ -> ());
        super#visit_ABorrow env bc

      method! visit_abstract_shared_borrow _ _ = raise Found

      method! visit_ALoan env lc =
        (match lc with
        | AMutLoan _ -> raise Found
        | ASharedLoan _
        | AEndedMutLoan _
        | AEndedSharedLoan _
        | AIgnoredMutLoan _
        | AEndedIgnoredMutLoan _
        | AIgnoredSharedLoan _ -> ());
        super#visit_ALoan env lc

      method! visit_VBorrow _ = raise Found
      method! visit_VLoan _ _ = raise Found
    end
  in
  try
    visitor#visit_abs () abs;
    true
  with Found -> false

let abs_has_markers (abs : abs) : bool =
  let visitor =
    object
      inherit [_] iter_abs
      method! visit_ty _ _ = ()
      method! visit_proj_marker _ pm = if pm = PNone then () else raise Found
    end
  in
  try
    List.iter (visitor#visit_tavalue ()) abs.avalues;
    false
  with Found -> true
