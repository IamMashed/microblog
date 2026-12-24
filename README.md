# Welcome to Microblog!

This is an example application featured in my [Flask Mega-Tutorial](https://blog.miguelgrinberg.com/post/the-flask-mega-tutorial-part-i-hello-world). See the tutorial for instructions on how to work with it.

The version of the application featured in this repository corresponds to the 2024 edition of the Flask Mega-Tutorial. You can find the 2018 and 2021 versions of the code [here](https://github.com/miguelgrinberg/microblog-2018). And if for any strange reason you are interested in the original code, dating back to 2012, that is [here](https://github.com/miguelgrinberg/microblog-2012).

## Local development

```
brew install uv redis && brew services start redis
make setup
make run        # http://127.0.0.1:5001
```

`make help` lists the rest: tests, background worker, and a debug mail server that prints outgoing mail.

## Known issues

- **Posting fails when Elasticsearch is down.** If `ELASTICSEARCH_URL` is set but the server isn't running,
  publishing a post shows an error page even though the post was saved, so it is easy to post twice.
  `SearchableMixin.after_commit` (`app/models.py`) calls `add_to_index` (`app/search.py`), which doesn't catch
  the connection error. The search page probably fails the same way (not tested).
  - Until it's fixed: run `make search` first, or comment out `ELASTICSEARCH_URL` in `.env`.
  - Planned fix: log the error and let the post through, then run `make reindex` to add missed posts to search.
