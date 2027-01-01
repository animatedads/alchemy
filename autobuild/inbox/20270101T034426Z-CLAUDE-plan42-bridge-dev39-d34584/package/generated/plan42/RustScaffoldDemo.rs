// Generated from Plan42 by plan42c.py -- Rust scaffold target
// Module: RustScaffoldDemo
// PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
// H4sIAAAAAAAC/6VUTW/bMAz9K4LOWbF0PRXYbUWxy1C0uxVBIFu0LUyWPH0ECQz995GOlbit
// 3WbbITEoUnyPT0/quQRfOtUFZQ2/5U+t0Jo9aGFurlnnbO1Ey6IHyYJlPoigSiw4sDoKh2sN
// sIdDaKz55JUE9hh9YL4UVWW1ZIUof4GRV3zFWyujBuxPFU9jwTdoLeaMRQr89rnnRrRUc/94
// d/fz+497zNkO49IaHzAIh47SPjgMdkJHjPpjiVYBnNALRbwBrS1PadXzwsrDAAb7ztF+DVWg
// 7wi+z6g74c7tlAk8jYk2Eo5TdROW8WnDCf865b0OQnSGp80q40kbC1Qm520MylDYCVR+S908
// oezPJIYMCYaL2OfYcvuC6GTMEcZkBAmlFg4WmF42znpQMgsoXD1QrB0Akq8nYr4+yRea0hGl
// rMOZKH0Wy7OOlXWtGDwBbadFoII+E0ispy7pdGIoahdf6ZLZX2IfbWtV4m0AD24H8k1fPAX0
// qJy66SjKjP5vbbXJNseLRcYaLXCyRkaD339pu5vBd6A9bP9j7MJZvMVzMw+xquZ1za5Qk7NV
// yyK8d7Dqa6/SHIHK2fZCLT5PALZOmHq4AfbC3V/SauBMI7w/LdKeDkzhP5mZduLY+D87uTLL
// zLXyE+rPXGBQ4K/km6kIIMqGn8YiopNXqRXKfPgmjbXjPT4/S8P6hrr5DkqsWF+tefoDGh9E
// rGoGAAA=
// PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END

#![allow(dead_code)]
#![allow(unused_variables)]
#![allow(unused_mut)]

const GREETING: &str = "hello";

fn double(x: i64) -> i64 {
    return (x * 2);
}

fn p42_user_main(name: String) {
    let mut n: i64 = 21;
    println!("{}", format!("{} {}", GREETING, name));
    if (double(n) == 42) {
        println!("{}", String::from("logic preserved"));
    } else {
        println!("{}", String::from("logic broken"));
    }
    for i in 0..3 {
        println!("{}", format!("i={}", i));
    }
    for item in vec![String::from("a"), String::from("b"), String::from("c")] {
        println!("{}", format!("item={}", item));
    }
}

fn main() {
    let mut _p42_args = std::env::args().skip(1);
    let _p42_arg_0: String = _p42_args.next().unwrap_or_else(|| "world".to_string());
    p42_user_main(_p42_arg_0);
}
