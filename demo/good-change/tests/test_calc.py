import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from calc import add, subtract, multiply, divide, power


def test_add():
    assert add(2, 3) == 5


def test_subtract():
    assert subtract(5, 3) == 2


def test_multiply():
    assert multiply(4, 3) == 12


def test_divide():
    assert divide(10, 2) == 5


def test_divide_by_zero():
    try:
        divide(1, 0)
    except ValueError:
        return
    raise AssertionError("divide by zero should raise ValueError")


def test_power():
    assert power(2, 3) == 8
