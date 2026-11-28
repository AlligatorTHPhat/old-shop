import json

import pytest
from pydantic import ValidationError

from seeding.config import SeedProfile, load_profile, profiles
from seeding.generate import generate


def test_frozen_legacy_dataset_hashes():
    assert generate("demo-v2")["digest"] == "317901cdd82e003a99b8e136928f863e5505f67a19166abe1bc2ad91223fecf4"
    assert generate("contract-small")["digest"] == "8312eff01eef786fa02150c2caaa070c7b60520ae1cf7263ddecba8daa004d86"


def test_polyglot_profile_has_deterministic_video_and_asset_provenance():
    first = generate("contract-polyglot")
    assert first == generate("contract-polyglot")
    assert len(first["videos"]) == 4
    assert first["provenance"]["asset_manifest_sha256"]
    assert all(v["content_type"] == "video/mp4" for v in first["videos"])


@pytest.mark.parametrize("name,scale", [("../demo-v2", 1), ("unknown", 1), ("demo-v2", True), ("contract-polyglot", 2)])
def test_profile_identity_and_scale_are_validated(name, scale):
    with pytest.raises(ValueError):
        load_profile(name, scale)


@pytest.mark.parametrize(
    "change", [{"sellers": 1000}, {"users": True}, {"typo": 1}, {"reference_time": "2026-11-27T00:00:00"}]
)
def test_invalid_profile_rejected_before_generation(change):
    payload, _ = load_profile("contract-polyglot")
    with pytest.raises(ValidationError):
        SeedProfile.model_validate_json(json.dumps({**payload, **change}))


def test_registry_discovers_profiles_and_rejects_asset_drift(monkeypatch, tmp_path):
    from seeding import config

    assert "contract-polyglot" in profiles()
    _, profile = load_profile("contract-polyglot")
    assets = tmp_path / "seeding/assets"
    assets.mkdir(parents=True)
    original = json.loads((config.DATABASE / "seeding/assets" / profile.asset_manifest).read_text())
    original["images"][0]["source"] = "missing.jpg"
    (assets / profile.asset_manifest).write_text(json.dumps(original))
    monkeypatch.setattr(config, "DATABASE", tmp_path)
    with pytest.raises(ValueError, match="Asset source"):
        config.assets(profile)
