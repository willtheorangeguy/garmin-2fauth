# Testing

```sh
python -m unittest discover -s tests -p "test_*.py"
docker compose config --quiet
```

Start the simulator and run `python scripts/ciq.py test` for Monkey C tests. See [development](development.md) and [compatibility](compatibility.md).
