use std::fmt;

pub enum Button {
    Append(i64),
    Multiply(i64),
    Divide(i64),
    DigitReplace(i64, i64),
    Octal,
    Backspace,
}

impl fmt::Display for Button {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Button::Append(value) => write!(formatter, "[{}]", value),
            Button::Multiply(value) => write!(formatter, "[*{}]", value),
            Button::Divide(value) => write!(formatter, "[/{}]", value),
            Button::DigitReplace(from, to) => write!(formatter, "[{}->{}]", from, to),
            Button::Octal => write!(formatter, "[oct]"),
            Button::Backspace => write!(formatter, "[bksp]"),
        }
    }
}
