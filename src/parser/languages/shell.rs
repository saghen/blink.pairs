use crate::parser::*;
use matcher_macros::define_matcher;

define_matcher!(ShellTokens {
    delimiters: [
        "(" => ")",
        "[" => "]",
        "{" => "}"
    ],
    line_comment: ["#"],
    block_string: ["\"" => "\"", "'" => "'"],
});

pub struct Shell;

impl Matcher for Shell {
    const TOKENS: &[u8] = ShellTokens::TOKENS;

    fn call(
        &mut self,
        matches: &mut Vec<Match>,
        line: &[u8],
        tokens: &[CharPos],
        idx: &mut usize,
        state: State,
        escaped: bool,
    ) -> State {
        // `#` only starts a comment at the start of a word, not in `$#`, `${#a}` or `a#b`
        let CharPos { byte, col } = tokens[*idx];
        if byte == b'#' && col > 0 && !b" \t;&|()<>`".contains(&line[col - 1]) {
            return state;
        }
        ShellTokens.call(matches, line, tokens, idx, state, escaped)
    }
}
