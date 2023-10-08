import unittest
import subprocess
import os

PROJECT_PATH = os.path.join(os.path.dirname(__file__) or '.', '..')
PROG_PATH = os.path.join(PROJECT_PATH, 'build/forth')
SRC_PATH = os.path.join(PROJECT_PATH, 'src/forth.fs')

CMD = f"cat {SRC_PATH} - | {PROG_PATH}"

print(CMD)

test_cases = [
    (b'8 5 + .', b'13 '),
    (b'0 .', b'0 '),
    (b'48 EMIT', b'0'),
    (b'ALLOC DUP 5 SWAP ! @ .', b'5 '),
    (b': x 4 * . ; 5 x', b'20 '),
    (b'1 2 >R . R> .', b'1 2 '),
    (b'3 DUP . .', b'3 3 '),
    (b'1 2 DROP .', b'1 '),
    (b'KEY A 1 + EMIT', b'B'),
    (b'3 4 SWAP . .', b'3 4 '),
    (b'9 TODIGIT EMIT', b'9'),
    (b'WORD test .WORD', b'test'),
    (b'WORD 42042 NUMBER .', b'42042'),
    (b'16 BASE ! 1F 3D + .', b'5C'),
    (b'HERE @ DUP ' +
     b'52 , ' +
     b'HERE @ SWAP - . @ .', b'4 52'),
    (b': x 2 . ; : y 5 . ; y x y', b'5 2 5 '),
    (b': x 2 . ; LATEST @ >CFA EXECUTE', b'2'),
    (b'-1 1 < . 1 -1 < .', b'1 0'),
    (b'-1 1 > . 1 -1 > .', b'0 1'),
    (b'-1 1 NEGATE = .', b'1'),
    # Basic loop with []
    (b': x [ HERE @ >R ] 0 . 1 - DUP [ \' 0!=BR , R> HERE @ - , ] ; 5 x',
     b'0 0 0 0 0'),
    # Basic loop with immediate words
    (b': LOOP2 HERE @ ; IMMED ' +
     b': UNTIL2 [\'] 0!=BR , HERE @ - , ; IMMED ' +
     b': x 5 LOOP2 0 . 1 - DUP UNTIL2 ; ' +
     b'3 x', b'0 0 0'),
    (b'5 SPACES', b'     '),
    (b'WORD x CREATE \' x >BODY HERE = .', b'0'),
    (b'2 ( Comment test 1 . ) 0 - .', b'2'),
    (b'2 \ Comment test 1 . \n 0 - .', b'2'),
    (b'HEX 10 DECIMAL .', b'16'),
    (b'BIN 1001 OCT .', b'11'),
    (b'3 2/ .', b'1'),
    (b'1 2 3 ROT . . .', b'1 3 2'),
    (b'S" Hello world!" TYPE', b'Hello world!'),
    (b'S" test" .', b'4'),
    (b'S" testing" 3 - TYPE', b'test'),
    (b'1 0 <> . 0 0 <> .', b'1 0'),
    (b'259 HERE ! HERE C@ .', b'3'),
    (b'1 1 XOR . 1 0 XOR . 0 1 XOR . 0 0 XOR .', b'0 1 1 0'),
    (b'1 CHARS .', b'1'),
    (b'1 CHAR+ .', b'2'),
    (b'-5 ABS . 5 ABS .', b'5 5'),
    (b'1 2 2DUP . . . .', b'2 1 2 1'),
    (b'1 2 3 4 2SWAP . . . .', b'3 4 1 2'),
    (b'1 2 OVER . . .', b'1 2 1'),
]

def runCmd(cmd, input=None):
    result = subprocess.run(
        cmd,
        input=input,
        capture_output=True,
        shell=True)
    return (result.returncode, result.stdout)

class Tests(unittest.TestCase):
    def test_works(self):
        for inp, out in test_cases:
            with self.subTest(input=inp, output=out):
                returncode, res = runCmd([CMD], inp)
                if returncode == 1:
                    self.fail(f"Unknown word: {res}")
                self.assertEqual(returncode, 0)
                self.assertIn(out, res)

    def test_unknown_word_crash(self):
        returncode, _ = runCmd([CMD], b'UNKWORD')
        self.assertEqual(returncode, 1)

if __name__ == '__main__':
    unittest.main()
