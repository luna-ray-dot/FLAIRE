import subprocess

from flask import Flask, abort, request


def listing(folder):
    out = subprocess.run("ls " + folder, shell=True, capture_output=True, text=True)
    return out.stdout.split()


def create_app():
    app = Flask(__name__)

    @app.get("/files")
    def files():
        folder = request.args.get("folder", "")
        if folder.startswith("/"):
            abort(400)
        return {"files": listing(folder or ".")}

    @app.get("/health")
    def health():
        return "ok"

    return app
