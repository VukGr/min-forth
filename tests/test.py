import unittest
import subprocess
import os

PROG_PATH = os.path.join(os.path.dirname(__file__) or '.', '..', 'build/forth')

test_cases = [
    (b'8 5 + .', b'13 '),
    (b'0 .', b'0 '),
    (b'48 EMIT', b'0'),
    (b'ALLOC DUP 5 SWAP ! @ .', b'5 '),
    (b': x LIT 4 * . ; 5 x', b'20 '), # TODO Update
    (b'1 2 >R . <R .', b'1 2 '),
    (b'3 DUP . .', b'3 3 '),
    (b'1 2 DROP .', b'1 '),
    (b'SCAN A 1 + EMIT', b'B'),
    (b'3 4 SWAP . .', b'3 4 '),
    (b'9 TODIGIT EMIT', b'9'),
    (b'WORD test .WORD', b'test'),
    (b'WORD 42042 NUMBER .', b'42042'),
    (b'16 BASE ! 1F 3D + .', b'5C'),
    (b'HERE @ DUP ' +
     b'52 , ' +
     b'HERE @ SWAP - . @ .', b'4 52'),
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
