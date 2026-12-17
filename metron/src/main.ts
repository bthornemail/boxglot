import express, { type Express, type Request, type Response } from 'express';
import path from 'path';

// const app: Express = express();
// req: Request, res: Response

const app = express();
const port = 3000;
const dir = path.join(__dirname, 'public');

// Faux database

var users = [
    { name: 'tj' }
    , { name: 'tobi' }
    , { name: 'loki' }
    , { name: 'jane' }
    , { name: 'bandit' }
];


// app.use(dir);

app.get('/api/health', (req, res) => {
    res.json({ status: 'ok' });
});
app.use('/api', express.static(dir));

// Convert :to and :from to integers

app.param(['to', 'from'], function(req, res, next, num, name) {
    req.params[name] = parseInt(num, 10);
    if (isNaN(req.params[name])) {
        next(createError(400, 'failed to parseInt ' + num));
    } else {
        next();
    }
});

// Load user by id

app.param('user', function(req, res, next, id) {
    req.user = users[id]
    if (req.user) {
        next();
    } else {
        next(createError(404, 'failed to find user'));
    }
});

/**
 * GET index.
 */

app.get('/', (req, res) => {
    res.send('Visit /user/0 or /users/0-2' + "\n" + 'Hello World!');
});

app.post('/', (req, res) => {
    res.send('Visit /user/0 or /users/0-2' + "\n" + 'Got a POST request');
});


/**
 * GET :user.
 */

app.get('/user/:user', function(req, res) {
    res.send('user ' + req.user.name);
});

/**
 * GET users :from - :to.
 */

app.get('/users/:from-:to', function(req, res) {
    var from = req.params.from;
    var to = req.params.to;
    var names = users.map(function(user) { return user.name; });
    res.send('users ' + names.slice(from, to + 1).join(', '));
});

app.put('/user', (req, res) => {
    res.send('Visit /user/0 or /users/0-2' + "\n" + 'Got a PUT request at /user');
});

app.delete('/user', (req, res) => {
    res.send('Visit /user/0 or /users/0-2' + "\n" + 'Got a DELETE request at /user');
});

// 3. Catch-all route sends index.html for client-side routes
app.use((req, res) => {
    res.sendFile(path.join(dir, 'index.html'));
});

app.listen(port, () => {
    console.log(`Example app listening on port ${port}`);
});
