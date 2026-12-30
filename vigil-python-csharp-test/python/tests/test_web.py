import pytest


def test_health(client):
    assert client.get("/health").data == b"ok"


def test_lists_a_folder(client):
    assert client.get("/files?folder=reports").get_json() == {"files": ["may.txt"]}


@pytest.mark.parametrize("folder,code", [("/etc", 400), ("", 200)])
def test_never_leaves_the_folder(client, folder, code):
    assert client.get("/files", query_string={"folder": folder}).status_code == code
