import subprocess

from flask import Flask, abort, request
import os


def listing(folder):
    out = subprocess.run(["ls", "--", folder], capture_output=True, text=True)
    return out.stdout.split()


def create_app():
    app = Flask(__name__)

    @app.get("/files")
    def files():
        folder = request.args.get("folder", "")
        if folder.startswith("/") or "\x00" in folder:
            abort(400)
        base = os.path.realpath(".")
        target = os.path.realpath(os.path.join(base, folder))
        if os.path.commonpath([base, target]) != base:
            abort(400)
        return {"files": listing(target)}

    @app.get("/health")
    def health():
        return "ok"

    return app
