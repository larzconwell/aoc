mod button;
mod parser;

use std::collections::HashSet;
use std::collections::VecDeque;
use std::io;

use button::Button;
use parser::Parser;

#[derive(Debug)]
enum RunError {
    IoError,
    ParseError,
}

impl From<io::Error> for RunError {
    fn from(_: io::Error) -> Self {
        Self::IoError
    }
}

fn octal(mut val: i64) -> i64 {
    let mut res = 0;
    let mut place = 1;

    while val > 0 {
        res += place * (val % 8);
        val /= 8;
        place *= 10;
    }

    res
}

fn digit_replace(mut val: i64, from: i64, to: i64) -> i64 {
    let mut res = 0;
    let mut place = 1;

    while val > 0 {
        let digit = val % 10;
        let new_digit = if digit == from { to } else { digit };

        res += place * new_digit;
        val /= 10;
        place *= 10;
    }

    res
}

fn parse_input_buttons(input: &str) -> Result<Vec<Button>, RunError> {
    let parser = parser::zero_or_more(parser::left(parser::button(), parser::any_whitespace));

    match parser.parse(input) {
        Ok((_, buttons)) => Ok(buttons),
        _ => Err(RunError::ParseError),
    }
}

fn evaluate_button(button: &Button, initial: i64) -> i64 {
    let result = match button {
        Button::Append(value) => initial * 10 + value,
        Button::Multiply(value) => initial * value,
        Button::Divide(value) => initial / value,
        Button::DigitReplace(from, to) => match *from == initial {
            true => *to,
            false => digit_replace(initial, *from, *to),
        },
        Button::Octal => octal(initial),
        Button::Backspace => initial / 10,
    };

    if result <= 9_999 {
        result
    } else {
        initial
    }
}

fn evaluate<'a>(buttons: &'a [Button]) -> i64 {
    let mut seen: HashSet<i64> = HashSet::with_capacity(20);
    let mut queue: VecDeque<i64> = VecDeque::with_capacity(20);

    seen.insert(0);
    queue.push_back(0);

    while let Some(value) = queue.pop_front() {
        buttons.iter().for_each(|button| {
            let result = evaluate_button(button, value);

            if !seen.contains(&result) {
                seen.insert(result);
                queue.push_back(result);
            }
        })
    }

    seen.iter().fold(0, |total, result| total + *result)
}

fn run() -> Result<i64, RunError> {
    let mut buttons_str = String::new();
    io::stdin().read_line(&mut buttons_str)?;

    let buttons = parse_input_buttons(&buttons_str)?;

    Ok(evaluate(&buttons))
}

fn main() {
    match run() {
        Ok(total) => println!("total: {}", total),
        Err(err) => println!("{:?}", err),
    }
}
