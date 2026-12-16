use std::result;

use button::Button;

pub type Result<'a, T> = result::Result<(&'a str, T), &'a str>;

pub trait Parser<'a, T> {
    fn parse(&self, input: &'a str) -> Result<'a, T>;
}

impl<'a, T, F: Fn(&'a str) -> Result<T>> Parser<'a, T> for F {
    fn parse(&self, input: &'a str) -> Result<'a, T> {
        self(input)
    }
}

// either returns a parser that calls parsera and if it fails fallsback to parserb.
pub fn either<'a, T, PA: Parser<'a, T>, PB: Parser<'a, T>>(
    parsera: PA,
    parserb: PB,
) -> impl Parser<'a, T> {
    move |input| parsera.parse(input).or_else(|_| parserb.parse(input))
}

// map returns a parser that calls the given parser and if successful maps the returned
// value with mapper.
pub fn map<'a, A, B, P: Parser<'a, A>, F: Fn(A) -> B>(parser: P, mapper: F) -> impl Parser<'a, B> {
    move |input| parser.parse(input).map(|(next, a)| (next, mapper(a)))
}

// pair returns a parser that calls the given parsers and collects the successful values
// in a tuple.
pub fn pair<'a, A, B, PA: Parser<'a, A>, PB: Parser<'a, B>>(
    parsera: PA,
    parserb: PB,
) -> impl Parser<'a, (A, B)> {
    move |input| {
        parsera
            .parse(input)
            .and_then(|(next, a)| parserb.parse(next).map(|(next, b)| (next, (a, b))))
    }
}

// left returns a parser that calls the given parsers and returns the value of the first
// parser.
pub fn left<'a, A, B, PA: Parser<'a, A>, PB: Parser<'a, B>>(
    parsera: PA,
    parserb: PB,
) -> impl Parser<'a, A> {
    map(pair(parsera, parserb), |(left, _right)| left)
}

// left returns a parser that calls the given parsers and returns the value of the second
// parser.
pub fn right<'a, A, B, PA: Parser<'a, A>, PB: Parser<'a, B>>(
    parsera: PA,
    parserb: PB,
) -> impl Parser<'a, B> {
    map(pair(parsera, parserb), |(_left, right)| right)
}

// zero_or_more returns a parser that calls the given parser until the parser returns Err,
// collecting the successful values into a vector.
pub fn zero_or_more<'a, T, P: Parser<'a, T>>(parser: P) -> impl Parser<'a, Vec<T>> {
    move |mut input| {
        let mut values = Vec::new();

        while let Ok((next, value)) = parser.parse(input) {
            input = next;
            values.push(value);
        }

        Ok((input, values))
    }
}

// literal returns a parser that returns Ok if input starts with the expected string,
// otherwise returns Err.
pub fn literal<'a>(expected: &'static str) -> impl Parser<'a, ()> {
    move |input: &'a str| match input.get(0..expected.len()) {
        Some(value) if value == expected => Ok((&input[expected.len()..], ())),
        _ => Err(input),
    }
}

// any_whitespace is a parser that consumes any whitespace characters at the beginning
// of the input string.
pub fn any_whitespace(input: &str) -> Result<'_, ()> {
    let mut count = 0;

    for char in input.chars() {
        if char.is_whitespace() {
            count += 1;
        } else {
            break;
        }
    }

    Ok((&input[count..], ()))
}

// digit is a parser that consumes and returns a digit 0-9 from the input string.
pub fn digit(input: &str) -> Result<'_, i64> {
    match input.chars().next() {
        Some(char) if char >= '0' && char <= '9' => Ok((&input[1..], (char as i64) - 48)),
        _ => Err(input),
    }
}

// button_multiply returns a parser that consumes an append button.
pub fn button_append<'a>() -> impl Parser<'a, Button> {
    map(digit, |digit| Button::Append(digit))
}

// button_multiply returns a parser that consumes a multiply button.
pub fn button_multiply<'a>() -> impl Parser<'a, Button> {
    map(right(literal("*"), digit), |digit| Button::Multiply(digit))
}

// button_divide returns a parser that consumes a divide button.
pub fn button_divide<'a>() -> impl Parser<'a, Button> {
    map(right(literal("/"), digit), |digit| Button::Divide(digit))
}

// button_digit_replace returns a parser that consumes a digit replace button.
pub fn button_digit_replace<'a>() -> impl Parser<'a, Button> {
    map(pair(digit, right(literal("->"), digit)), |(from, to)| {
        Button::DigitReplace(from, to)
    })
}

// button_octal returns a parser that consumes an octal button.
pub fn button_octal<'a>() -> impl Parser<'a, Button> {
    map(literal("oct"), |_| Button::Octal)
}

// button_backspace returns a parser that consumes a backspace button.
pub fn button_backspace<'a>() -> impl Parser<'a, Button> {
    map(literal("bksp"), |_| Button::Backspace)
}

// button returns a parser that consumes one button from the input string.
pub fn button<'a>() -> impl Parser<'a, Button> {
    right(
        literal("["),
        left(
            either(
                button_multiply(),
                either(
                    button_divide(),
                    either(
                        button_digit_replace(),
                        either(button_append(), either(button_octal(), button_backspace())),
                    ),
                ),
            ),
            literal("]"),
        ),
    )
}
