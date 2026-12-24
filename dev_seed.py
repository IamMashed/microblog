"""Fill the local database with sample people, posts and messages: `make seed`.

Everyone signs in with the password below. It is for local use only, so this refuses to touch
anything but a SQLite database, or one that already has users.
"""
import sys
from datetime import datetime, timedelta, timezone
import sqlalchemy as sa
from microblog import app
from app import db
from app.models import Message, Post, User

PASSWORD = 'microblog-dev'

PEOPLE = {
    'alice': 'Trail runner and amateur baker.',
    'bob': 'Fixes old radios. Breaks new ones.',
    'carmen': 'Fotógrafa en Valencia.',
    'dan': 'Learning Flask one chapter at a time.',
    'erin': 'New here, following nobody yet.',
}
FOLLOWS = {
    'alice': ['bob', 'carmen'],
    'bob': ['alice'],
    'carmen': ['alice', 'dan'],
    'dan': ['alice', 'bob', 'carmen'],
}
# author, hours ago, language, text
POSTS = [
    ('alice', 70, 'en', 'First loaf of the week came out of the oven looking like a brick.'),
    ('bob', 52, 'en', 'Got a 1958 transistor radio working again. It only picks up static, but good static.'),
    ('carmen', 47, 'es', 'Hoy la luz en la playa era perfecta para hacer fotos.'),
    ('dan', 30, 'en', 'Finally understood why you redirect after a form post.'),
    ('alice', 26, 'en', 'Ran ten miles before breakfast. Regretted nine of them.'),
    ('erin', 20, 'en', 'Hello everyone, just signed up to see what this is about.'),
    ('carmen', 9, 'es', 'Mañana salgo temprano a fotografiar el mercado central.'),
    ('bob', 5, 'en', 'Does anyone have a spare knob for an old kitchen radio?'),
    ('dan', 3, 'en', 'Background jobs are just a to-do list for another process.'),
    ('alice', 1, 'en', 'Second loaf was a success. Bob, you can have half.'),
]
# sender, recipient, hours ago, text
MESSAGES = [
    ('bob', 'alice', 4, 'Half a loaf for a repaired radio?'),
    ('carmen', 'alice', 2, 'Can I photograph your bread for a project?'),
    ('alice', 'dan', 6, 'Nice post about redirects.'),
]


def main():
    if db.engine.url.get_backend_name() != 'sqlite':
        sys.exit('Refusing: this is not a local SQLite database.')
    if db.session.scalar(sa.select(sa.func.count()).select_from(User)):
        sys.exit('Refusing: the database already has users.')
    now = datetime.now(timezone.utc)
    users = {}
    for name, about in PEOPLE.items():
        users[name] = User(username=name, email=f'{name}@example.com', about_me=about)
        users[name].set_password(PASSWORD)
    db.session.add_all(users.values())
    db.session.flush()
    for name, others in FOLLOWS.items():
        for other in others:
            users[name].follow(users[other])
    for name, hours, language, body in POSTS:
        db.session.add(Post(author=users[name], body=body, language=language,
                            timestamp=now - timedelta(hours=hours)))
    for sender, recipient, hours, body in MESSAGES:
        db.session.add(Message(author=users[sender], recipient=users[recipient],
                               body=body, timestamp=now - timedelta(hours=hours)))
    db.session.commit()
    print(f'Added {len(users)} users, {len(POSTS)} posts, {len(MESSAGES)} messages: {", ".join(users)}')


if __name__ == '__main__':
    with app.app_context():
        main()
