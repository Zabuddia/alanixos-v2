"""Play a synced Jellyfin item or an Invidious video in Kodi."""

import json
import re
import socket
import time
import unicodedata
from codecs import getincrementaldecoder
from urllib.parse import parse_qs, urlencode, urlparse
from urllib.request import urlopen

from power import MediaError, wait_for

VIDEO_ID = re.compile(r"[A-Za-z0-9_-]{11}")


def rpc(method, params=None):
    request = {"jsonrpc": "2.0", "id": 1, "method": method}
    if params is not None:
        request["params"] = params
    try:
        with socket.create_connection(("127.0.0.1", 9090), 3) as connection:
            connection.sendall(json.dumps(request).encode())
            return read_reply(connection, method)
    except OSError as error:
        raise MediaError(f"Kodi did not answer {method}") from error


def read_reply(connection, method):
    decoder = json.JSONDecoder()
    utf8 = getincrementaldecoder("utf-8")()
    body = ""
    total = 0
    deadline = time.monotonic() + 5
    # TCP can split replies across reads and carry notifications before a reply.
    while total < 8 * 1024 * 1024 and time.monotonic() < deadline:
        chunk = connection.recv(65536)
        if not chunk:
            break
        total += len(chunk)
        try:
            body = (body + utf8.decode(chunk)).lstrip()
        except UnicodeError as error:
            raise MediaError("Kodi returned an invalid UTF-8 reply") from error
        while body:
            try:
                reply, end = decoder.raw_decode(body)
            except json.JSONDecodeError:
                break
            body = body[end:].lstrip()
            if not isinstance(reply, dict) or reply.get("id") != 1:
                continue
            if "error" in reply:
                raise MediaError(f"Kodi rejected {method}: {reply['error'].get('message', 'unknown error')}")
            if "result" in reply:
                return reply["result"]
    raise MediaError(f"Kodi returned an invalid reply to {method}")


def normalized(title):
    return "".join(char for char in unicodedata.normalize("NFKC", title).casefold() if char.isalnum())


def select_one(items, label):
    if len(items) == 1:
        return items[0]
    if items:
        raise MediaError(f"More than one match for {label}. Give a more specific title or year.")
    raise MediaError(f"No matching {label} was found")


def is_jellyfin(item):
    return item.get("file", "").startswith("plugin://plugin.video.jellyfin/")


def movie(title, year=None):
    items = rpc("VideoLibrary.GetMovies", {"properties": ["title", "year", "file"]})
    return select_one([
        item for item in items.get("movies", [])
        if is_jellyfin(item) and normalized(item["title"]) == normalized(title)
        and (year is None or item["year"] == year)
    ], f"Jellyfin movie {title!r}")


def episode(show, season, number):
    items = rpc("VideoLibrary.GetEpisodes", {
        "properties": ["title", "showtitle", "season", "episode", "file"],
    })
    return select_one([
        item for item in items.get("episodes", [])
        if is_jellyfin(item) and normalized(item["showtitle"]) == normalized(show)
        and item["season"] == season and item["episode"] == number
    ], f"Jellyfin episode {show!r} S{season:02d}E{number:02d}")


def youtube_id(query):
    if VIDEO_ID.fullmatch(query):
        return query
    url = urlparse(query)
    if url.hostname in {"youtube.com", "www.youtube.com", "m.youtube.com"}:
        path = url.path.strip("/").split("/")
        candidate = path[-1] if path[0] in {"shorts", "live", "embed"} else parse_qs(url.query).get("v", [""])[0]
    elif url.hostname == "youtu.be":
        candidate = url.path.strip("/")
    else:
        return None
    if not VIDEO_ID.fullmatch(candidate):
        raise MediaError("The YouTube URL does not contain a valid video ID")
    return candidate


def invidious_video(base_url, query):
    video_id = youtube_id(query)
    path = f"videos/{video_id}" if video_id else f"search?{urlencode({'q': query, 'type': 'video'})}"
    try:
        with urlopen(f"{base_url}/api/v1/{path}", timeout=10) as response:
            data = json.load(response)
    except (OSError, ValueError) as error:
        raise MediaError("The Invidious video lookup failed") from error
    if video_id:
        if not isinstance(data, dict) or not data.get("title"):
            raise MediaError("Invidious did not return this video")
        return {"videoId": video_id, "title": data["title"]}
    if not isinstance(data, list):
        raise MediaError("Invidious did not return search results")
    videos = [
        item for item in data
        if isinstance(item, dict) and item.get("type") == "video"
        and VIDEO_ID.fullmatch(str(item.get("videoId", ""))) and item.get("title")
        and not item.get("isUpcoming") and (item.get("lengthSeconds") or 0) > 0
    ]
    title = normalized(query)
    exact = [item for item in videos if normalized(item["title"]) == title]
    partial = [item for item in videos if title in normalized(item["title"])]
    return select_one(exact or partial, f"YouTube video {query!r}")


def playing_item():
    for player in rpc("Player.GetActivePlayers"):
        if player["type"] == "video":
            item = rpc("Player.GetItem", {
                "playerid": player["playerid"], "properties": ["title", "file"],
            })["item"]
            # An open player can still be paused or buffering.
            properties = rpc("Player.GetProperties", {"playerid": player["playerid"], "properties": ["speed"]})
            if properties["speed"] > 0:
                return item
    return {}


def play(kind, arguments, invidious):
    if kind == "youtube":
        video = invidious_video(invidious, *arguments)
        title = video["title"]
        plugin = "plugin://plugin.video.invidious/?" + urlencode({"action": "play_video", "video_id": video["videoId"]})
        rpc("Player.Open", {"item": {"file": plugin}})

        def matches():
            item = playing_item()
            return item.get("file") == plugin or normalized(item.get("title") or item.get("label", "")) == normalized(title)
    else:
        media = movie(*arguments) if kind == "movie" else episode(*arguments)
        title = media["title"]
        media_id = media[f"{kind}id"]
        rpc("Player.Open", {"item": {f"{kind}id": media_id}, "options": {"resume": True}})

        def matches():
            item = playing_item()
            return (item.get("type"), item.get("id")) == (kind, media_id) or item.get("file") == media["file"]

    wait_for(matches, 30, f"Kodi did not confirm playback of {title!r}")
    return title
