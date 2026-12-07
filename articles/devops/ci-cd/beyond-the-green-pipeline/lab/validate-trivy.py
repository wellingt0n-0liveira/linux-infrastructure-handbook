#!/usr/bin/env python3
import json
import sys


def validate(data):
    if not isinstance(data, dict) or data.get('SchemaVersion') != 2:
        raise ValueError('Unsupported schema')
    results = data.get('Results')
    if not isinstance(results, list) or not results:
        raise ValueError('Missing scan results')
    classes = set()
    for result in results:
        if not isinstance(result, dict) or not result.get('Target') or not result.get('Type'):
            raise ValueError('Invalid target')
        classes.add(result.get('Class'))
        findings = result.get('Vulnerabilities')
        if findings is not None and not isinstance(findings, list):
            raise ValueError('Invalid vulnerabilities field')
        if findings:
            raise ValueError('Findings present in filtered report')
    if not {'os-pkgs', 'lang-pkgs'} <= classes:
        raise ValueError('Expected OS and language targets missing')
    return len(results)


if __name__ == '__main__':
    try:
        with open(sys.argv[1], encoding='utf-8') as f:
            count = validate(json.load(f))
        print(f'Targets={count}; filtered findings=0')
    except (OSError, ValueError, TypeError, IndexError) as exc:
        sys.exit(str(exc))
