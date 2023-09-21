import unittest
import subprocess
import os

PROG_PATH = os.path.join(os.path.dirname(__file__) or '.', '..', 'build/forth')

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
    (b'-1 1 NEG = .', b'1'),
    # Basic loop with []
    (b': x [ HERE @ >R ] 0 . 1 - DUP [ \' 0!=BR , R> HERE @ - , ] ; 5 x',
     b'0 0 0 0 0'),
    # Basic loop with immediate words
    (b': LOOP HERE @ ; IMMED ' +
     b': UNTIL [\'] 0!=BR , HERE @ - , ; IMMED ' +
     b': x 5 LOOP 0 . 1 - DUP UNTIL ; ' +
     b'3 x', b'0 0 0')
]

def runCmd(cmd, input=None):
    result = subprocess.run(
        cmd,
        input=input,
        capture_output=True)
    return result.stdout

class Tests(unittest.TestCase):
    def test_works(self):
        for inp, out in test_cases:
            with self.subTest(input=inp, output=out):
                self.assertIn(out, runCmd([PROG_PATH], inp))

    def test_unknown_word_crash(self):
        result = subprocess.run(
            [PROG_PATH],
            input=b'UNKWORD',
            capture_output=True)
        self.assertEqual(result.returncode, 1)

if __name__ == '__main__':
    unittest.main()
