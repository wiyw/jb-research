#!/usr/bin/env python3
"""Add a machine-readable outcome file to a Cinder27 source tree.

The stock app keeps ModuleOutcome in memory for the UI only. The test sweep
needs to know when a module finished (and how) without a fixed sleep, so this
patch appends a small writer to LabCore.swift. It is applied to a *copy* of
Sources/ by build-device.sh when AUTOMATION=1; the vendored sources are left
untouched.
"""
import sys

path = sys.argv[1]
src = open(path, encoding="utf-8").read()

anchor = """    var failed: Bool = false
}"""

helper = """    var failed: Bool = false
}

struct CinderOutcomeRecord: Codable {
    var module_id: String
    var headline: String
    var detail: String
    var evidence: [String]
    var elapsed_ms: Int
    var failed: Bool
    var finished_at: String
}

/// Writes every finished module to Application Support/cinder27-outcomes.json.
/// The sweep polls that file instead of guessing at a sleep interval.
func persistCinderOutcome(_ id: String, _ out: ModuleOutcome) {
    let path = Container.appSupport.appendingPathComponent("cinder27-outcomes.json")
    var all: [String: CinderOutcomeRecord] = [:]
    if let data = try? Data(contentsOf: path),
       let decoded = try? JSONDecoder().decode([String: CinderOutcomeRecord].self, from: data) {
        all = decoded
    }
    all[id] = CinderOutcomeRecord(
        module_id: id,
        headline: out.headline,
        detail: out.detail,
        evidence: out.evidence,
        elapsed_ms: out.elapsedMs,
        failed: out.failed,
        finished_at: ISO8601DateFormatter().string(from: Date())
    )
    if let data = try? JSONEncoder().encode(all) {
        try? data.write(to: path, options: .atomic)
    }
}"""

if anchor not in src:
    sys.exit("anchor for ModuleOutcome not found")
src = src.replace(anchor, helper, 1)

old = """                    self.outcomes[module.id] = out
                    self.running.remove(module.id)"""
new = """                    self.outcomes[module.id] = out
                    self.running.remove(module.id)
                    persistCinderOutcome(module.id, out)"""

count = src.count(old)
if count != 2:
    sys.exit(f"expected 2 outcome assignments, found {count}")
src = src.replace(old, new)

open(path, "w", encoding="utf-8").write(src)
print(f"patched {path}")
