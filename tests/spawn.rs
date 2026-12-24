// Handy starts the hook as "hooks\transcription", with no extension. This checks
// that Windows runs our program under that name, started the same way (Rust's Command).
use std::io::Write;
use std::process::{Command, Stdio};
fn main() {
    let hook = std::env::args().nth(1).unwrap();
    let mut c = Command::new(hook).env("HANDY_HOOK_TEST", "1").stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().unwrap();
    c.stdin.take().unwrap().write_all("Barred by race judicata under Section one thirty eight.".as_bytes()).unwrap();
    let out = c.wait_with_output().unwrap();
    assert_eq!(String::from_utf8_lossy(&out.stdout), "Barred by res judicata under Section 138.");
    println!("hook ran");
}
