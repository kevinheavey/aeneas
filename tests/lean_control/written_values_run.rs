//! Run the functions of `written_values.rs` and print what they leave.
mod written_values;
use written_values::{flat, table};

fn run_table(name: &str, f: fn(&mut [&mut [u64]])) {
    let mut rows = vec![vec![1, 2, 3], vec![4, 5, 6], vec![6, 7, 8, 9]];
    let mut table: Vec<&mut [u64]> = rows.iter_mut().map(|row| row.as_mut_slice()).collect();
    f(&mut table);
    println!("table.{name} {rows:?}");
}

fn run_flat(name: &str, f: fn(&mut Vec<u64>)) {
    let mut values = vec![1, 2, 3, 4, 5];
    f(&mut values);
    println!("flat.{name} {values:?}");
}

fn main() {
    run_table("index", table::index);
    run_table("index_loop", table::index_loop);
    run_table("nested_loops", table::nested_loops);
    run_table("early_exit", table::early_exit);
    run_table("enumerate", table::enumerate);
    run_table("zip", table::zip);
    run_table("zip_short", table::zip_short);
    run_table("returned_row", table::returned_row);
    run_table("get_mut", table::get_mut);
    run_table("through_trait", table::through_trait);
    run_table("method", table::method);
    run_table("skipped_rows", table::skipped_rows);
    run_flat("zip", flat::zip);
    run_flat("loops_in_a_row", flat::loops_in_a_row);
    run_flat("struct_loops", flat::struct_loops);
    run_flat("matched", flat::matched);
    run_flat("slice_pattern", flat::slice_pattern);
    run_flat("constructors", flat::constructors);
    run_flat("closure_early_return", flat::closure_early_return);
    run_flat("closure_by_value", flat::closure_by_value);
    run_flat("nested_closures", flat::nested_closures);
    run_flat("skipped", flat::skipped);
    run_flat("question", flat::question);
    run_flat("arms", flat::arms);
    run_flat("pieces", flat::pieces);
    run_flat("pieces_in_loop", flat::pieces_in_loop);
    run_flat("runs", flat::runs);
    run_flat("local_closure", flat::local_closure);
    run_flat("optional", flat::optional);
    run_flat("two_iterators", flat::two_iterators);
    run_flat("three_iterators", flat::three_iterators);
    run_flat("leave_first", flat::leave_first);
    run_flat("loops_then_leave", flat::loops_then_leave);
    run_flat("zip_both", flat::zip_both);
    run_flat("zip_three", flat::zip_three);
    run_flat("zip_leaves", flat::zip_leaves);
    run_flat("chunks", flat::chunks);
    run_flat("zip_chunks", flat::zip_chunks);
    run_flat("collected", flat::collected);
    run_flat("collected_pieces", flat::collected_pieces);
    run_flat("collected_in_loop", flat::collected_in_loop);
    run_flat("passed_on", flat::passed_on);
    run_flat("two_passed", flat::two_passed);
    run_flat("passed_slot", flat::passed_slot);
    run_flat("passed_borrow", flat::passed_borrow);
    run_flat("chars", flat::chars);
    run_flat("passed_dyn", flat::passed_dyn);
    run_flat("escapes", flat::escapes);
    run_flat("sinks", flat::sinks);
    run_flat("optional_outputs", flat::optional_outputs);
    run_flat("changed_in_place", flat::changed_in_place);
    run_flat("after_exits", flat::after_exits);
    run_flat("outer_items", flat::outer_items);
    run_flat("branches_in_loops", flat::branches_in_loops);
    run_flat("partly_moved", flat::partly_moved);
    run_flat("callbacks_with_mut_args", flat::callbacks_with_mut_args);
    run_flat("iterators_over_fields", flat::iterators_over_fields);
    std::panic::set_hook(Box::new(|_| ()));
    assert!(std::panic::catch_unwind(|| run_flat("no_width", flat::no_width)).is_err());
    println!("flat.no_width failed");
}
