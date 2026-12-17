import process from 'node:process';
import http from 'node:http';
import { createServer, request } from 'node:http';
import { connect } from 'node:net';
import { URL } from 'node:url';
import { spawn } from 'node:child_process';
import { once } from 'node:events';

import { promisify } from 'node:util';
import child_process from 'node:child_process';

const PORT = 8200;
const JSON_PORT = 8200;
const TEXT_PORT = 8888;

const HTTP_PATH = '/';;
const HOSTNAME = 'localhost';
const HOST_IP = '127.0.0.1';
const HOST_URL = `http://${HOSTNAME}`;
const HOST_HTTP = `${HOST_URL}:${PORT}`;

const SOCKS5_PORT = 8020;;
const SOCKS5_URL = `socks5h://${HOST_IP}:${SOCKS5_PORT}`;

/*
const proxyConfig = {
    http_proxy: `http://proxy.example.com:8080`,
    https_proxy: `https://proxy.example.com:8443`,
    no_proxy: `localhost,127.0.0.1,.internal.example.com`,
};
http.setGlobalProxyFromEnv(proxyConfig);
*/
const socks5Config = {
    http_proxy: SOCKS5_URL,
    https_proxy: SOCKS5_URL,
    all_proxy: SOCKS5_URL
}
// Creating a custom agent with custom proxy support.
const agent = new http.Agent({ proxyEnv: socks5Config });
http.request({
    hostname: HOSTNAME,
    port: PORT,
    path: HTTP_PATH,
    agent,
}, (res) => {
    // This request will be proxied through proxy.example.com:8080 using the HTTP protocol.
    console.log(`PROXY STATUS: ${res.statusCode}`);
});
function pub() {
    // Subsequent requests will use the configured proxies
    http.get(HOST_HTTP, (res) => {
        // This request will be proxied through proxy.example.com:8080
        console.log(`PROXY GET STATUS: ${res.statusCode}`);
    });
}
function sub() {
    fetch(HOST_HTTP, (res) => {
        // This request will be proxied through proxy.example.com:8443
        console.log(`PROXY FETCH STATUS: ${res.statusCode}`);
    });
}
async function spawnProxy(command) {
    if (command) {
        const exec = promisify(child_process.exec);
        const controller = new AbortController();
        const { signal } = controller;
        const { stdout, stderr } = await exec(`pwd`, { signal }, (error) => {
            console.error(error); // an AbortError
        });

        console.log('stdout:', stdout);
        console.error('stderr:', stderr);

        return () => controller.abort();
    }
    const socks5 = spawn('ssh', [
        '-D', SOCKS5_PORT, // • 127.0.0.1:1080 opens a local SOCKS5 listener on port 1080.
        '-p', '22',
        '-f', // runs SSH in the background.
        '-N', // tells SSH not to execute a remote command (just forward ports).
        //        '-q', '-C',
        'root@matroid-garden.com'
    ]);
    socks5.once("connected", (data) => {
        console.log(`child process connected with code ${data}`);
    });
    socks5.stdout.on('data', (data) => {
        console.log(`socks5 stdout: ${data}`);
    });

    socks5.stderr.on('data', (data) => {
        console.error(`socks5 stderr: ${data}`);
    });

    const [code] = await once(socks5, 'socks5 close');
    console.log(`child process exited with code ${code}`);
    if (code != 0) throw Error("Socks5 error 6688");

    // Create an HTTP tunneling proxy

    const proxy = createServer((req, res) => {
        res.writeHead(200, { 'Content-Type': 'text/plain' });
        res.end('okay');
    });
    proxy.on('connect', (req, clientSocket, head) => {
        // Connect to an origin server
        const { port, hostname } = new URL(`http://${req.url}`);
        const serverSocket = connect(port || 80, hostname, () => {
            clientSocket.write('HTTP/1.1 200 Connection Established\r\n' +
                'Proxy-agent: Node.js-Proxy\r\n' +
                '\r\n');
            serverSocket.write(head);
            serverSocket.pipe(clientSocket);
            clientSocket.pipe(serverSocket);
        });
    });

    // Now that proxy is running
    proxy.listen(TEXT_PORT, HOST_IP, () => {
        // Make a request to a tunneling proxy
        const options = {
            port: TEXT_PORT,
            host: HOST_IP,
            method: 'CONNECT',
            path: 'www.google.com:80',
        };

        const req = request(options);
        req.end();

        req.on('connect', (res, socket, head) => {
            console.log('got connected!');

            // Make a request over an HTTP tunnel
            socket.write('GET / HTTP/1.1\r\n' +
                'Host: www.google.com:80\r\n' +
                'Connection: close\r\n' +
                '\r\n');
            socket.on('data', (chunk) => {
                console.log(chunk.toString());
            });
            socket.on('end', () => {
                proxy.close();
            });
        });
    });
}


function onUpgrade() {
    // Create an HTTP server
    const server = http.createServer((req, res) => {
        res.writeHead(200, { 'Content-Type': 'text/plain' });
        res.end('okay');
    });
    server.on('upgrade', (req, stream, head) => {
        stream.write('HTTP/1.1 101 Web Socket Protocol Handshake\r\n' +
            'Upgrade: WebSocket\r\n' +
            'Connection: Upgrade\r\n' +
            '\r\n');

        stream.pipe(stream); // echo back
    });

    // Now that server is running
    server.listen(TEXT_PORT, HOST_IP, () => {

        // make a request
        const options = {
            port: TEXT_PORT,
            host: HOST_IP,
            headers: {
                'Connection': 'Upgrade',
                'Upgrade': 'websocket',
            },
        };

        const req = http.request(options);
        req.end();

        req.on('upgrade', (res, stream, upgradeHead) => {
            console.log('got upgraded!');
            stream.end();
            process.exit(0);
        });
    });
}


// Create a local server to receive data from
const server = http.createServer((request, res) => {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.write(JSON.stringify({
        data: 'Hello World!',
    }));
});
server.listen(JSON_PORT);

spawnProxy().then(() => {
    console.log("Listen to the request event");
    server.on('request', (request, res) => {
        //res.writeHead(200, { 'Content-Type': 'application/json' });
        res.write(JSON.stringify({
            data: 'Hello World!',
        }));
    });
});
