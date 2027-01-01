from lib.api import health, version


def test_health():
    assert health() == "ok"


def test_version():
    assert version() == "1.0.0"
