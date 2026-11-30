"""Valida o SQL compilado dos testes genéricos implementados no projeto."""

import argparse
import json
from pathlib import Path

from sqlfluff.core import FluffConfig, Linter


GENERIC_TESTS = {
    "same_grain",
    "same_row_count",
    "unique_combination",
    "valid_source_casts",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=Path("target/manifest.json"))
    manifest_path = parser.parse_args().manifest
    if not manifest_path.is_file():
        raise SystemExit("Execute dbt compile antes de validar o SQL das macros.")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    linter = Linter(
        config=FluffConfig.from_root(
            overrides={
                "dialect": "databricks",
                "templater": "raw",
                "rules": "CP01,CP02,CP03,CP04,CP05,LT01",
            },
        ),
    )
    tested = set()
    checked = 0
    errors = 0

    for node in manifest["nodes"].values():
        macro = (node.get("test_metadata") or {}).get("name")
        code = node.get("compiled_code")
        if macro not in GENERIC_TESTS or not code:
            continue

        tested.add(macro)
        checked += 1
        result = linter.lint_string(code.strip() + "\n", fname=node["name"])
        for violation in result.get_violations():
            errors += 1
            print(f"{node['name']}:{violation.line_no}: {violation.rule_code()} {violation.desc()}")

    missing = GENERIC_TESTS - tested
    if missing:
        raise SystemExit(f"Macros sem SQL compilado: {', '.join(sorted(missing))}. Execute dbt compile.")

    print(f"{checked} instâncias de {len(tested)} macros. {errors} violações.")
    return int(bool(errors))


if __name__ == "__main__":
    raise SystemExit(main())
