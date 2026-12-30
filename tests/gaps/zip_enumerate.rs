pub fn z2(roles: &mut [u32], local: Vec<bool>) {
    for (i, (role, local)) in roles.iter_mut().zip(local).enumerate() {
        if local { *role = i as u32; }
    }
}
