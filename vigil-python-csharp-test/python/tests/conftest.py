import pytest

from shop import create_app


@pytest.fixture
def client(tmp_path, monkeypatch):
    (tmp_path / "reports").mkdir()
    (tmp_path / "reports" / "may.txt").write_text("may")
    monkeypatch.chdir(tmp_path)
    return create_app().test_client()
