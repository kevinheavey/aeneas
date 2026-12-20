//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::collections::BTreeMap;
use std::ops::Bound::{Excluded, Unbounded};

type Map = BTreeMap<u64, u32>;

pub fn previous(map: &Map, limit: u64) -> Option<u32> {
    map.range(..limit).next_back().map(|(_, &v)| v)
}

pub fn at_or_before(map: &Map, limit: u64) -> Option<u32> {
    map.range(..=limit).next_back().map(|(_, &v)| v)
}

pub fn following(map: &Map, start: u64) -> Option<u64> {
    map.range((Excluded(start), Unbounded))
        .next()
        .map(|(&k, _)| k)
}

pub fn mixed(map: &Map) -> (u32, u32, u32, bool) {
    let mut entries = map.range(2..=8);
    let first = *entries.next().unwrap().1;
    let last = *entries.next_back().unwrap().1;
    let middle = *entries.next_back().unwrap().1;
    (first, last, middle, entries.next().is_none())
}

#[verify::test]
pub fn check() {
    let empty = Map::new();
    assert!(empty.is_empty());
    assert!(previous(&empty, 0).is_none());
    let mut map = Map::default();
    assert!(map.insert(5, 40).is_none());
    assert!(map.insert(8, 80).is_none());
    assert!(map.insert(1, 10).is_none());
    assert!(map.insert(2, 20).is_none());
    assert!(map.insert(5, 50) == Some(40));
    assert!(map.len() == 4);
    assert!(*map.first_key_value().unwrap().0 == 1);
    assert!(*map.last_key_value().unwrap().0 == 8);
    assert!(previous(&map, 1).is_none());
    assert!(previous(&map, 5) == Some(20));
    assert!(at_or_before(&map, 5) == Some(50));
    assert!(following(&map, 5) == Some(8));
    assert!(following(&map, 8).is_none());
    assert!(map.range(2..2).next().is_none());
    assert!(*map.range(5..).next().unwrap().0 == 5);
    assert!(*map.range(..).next_back().unwrap().0 == 8);
    assert!(matches!(mixed(&map), (20, 80, 50, true)));
    assert!(map.contains_key(&5));
    assert!(*map.get_key_value(&5).unwrap().1 == 50);
    assert!(*map.get(&2).unwrap() == 20);
    assert!(map.remove(&2) == Some(20));
    assert!(map.remove(&2).is_none());
    assert!(map.len() == 3);
    assert!(previous(&map, 5) == Some(10));
}

#[test]
fn native() {
    check();
}

#[test]
#[should_panic]
fn equal_exclusive_bounds_after_last_removal() {
    let mut map = Map::new();
    map.insert(1, 1);
    map.remove(&1);
    // An allocated root still checks the query even when empty.
    let _ = map.range((Excluded(2), Excluded(2)));
}

#[test]
#[should_panic]
fn descending_bounds() {
    let mut map = Map::new();
    map.insert(1, 1);
    let _ = map.range((std::ops::Bound::Included(9), Excluded(2)));
}

#[test]
fn retain_original_key() {
    use std::cmp::Ordering;

    #[derive(Debug)]
    struct Key(u8, u8);
    impl PartialEq for Key {
        fn eq(&self, rhs: &Self) -> bool {
            self.0 == rhs.0
        }
    }
    impl Eq for Key {}
    impl Ord for Key {
        fn cmp(&self, rhs: &Self) -> Ordering {
            self.0.cmp(&rhs.0)
        }
    }
    impl PartialOrd for Key {
        fn partial_cmp(&self, rhs: &Self) -> Option<Ordering> {
            Some(self.cmp(rhs))
        }
    }
    let mut map = BTreeMap::new();
    assert_eq!(map.insert(Key(2, 6), 30), None);
    assert_eq!(map.insert(Key(2, 9), 31), Some(30));
    let (key, value) = map.get_key_value(&Key(2, 0)).unwrap();
    assert_eq!((key.1, *value), (6, 31));
}
