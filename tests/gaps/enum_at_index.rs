#[derive(Clone, Copy)]
    pub enum Event { Demand(usize), Weak }
    pub fn number(events: &[Event], at: usize) -> Option<usize> {
        match events[at] { Event::Demand(n) => Some(n), Event::Weak => None }
    }
