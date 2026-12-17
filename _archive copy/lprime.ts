import net from 'node:net';
import {
  Worker,
  isMainThread,
  parentPort,
  workerData,
} from('node:worker_threads');

if (isMainThread) {
    const worker = new Worker(__filename, {
	workerData: port,
    });
    worker.on('message', resolve);
    worker.once('error', reject);
    worker.once('exit', (code) => {
	if (code !== 0)
	    reject(new Error(`Worker stopped with exit code ${code}`));
    });
    const server = net.createServer();
    server.listen(bound); // Adopt as a server, or pass to new net.Socket() instead.

} else {
    const script = workerData;
    const sab = new SharedArrayBuffer(1024);
    const ta = new Uint8Array(sab);

    ta[0]; // 0
    ta[0] = 5; // 5

    Atomics.add(ta, 0, 12); // 5
    Atomics.load(ta, 0); // 17

    Atomics.and(ta, 0, 1); // 17
    Atomics.load(ta, 0); // 1

    Atomics.compareExchange(ta, 0, 5, 12); // 1
    Atomics.load(ta, 0); // 1

    Atomics.exchange(ta, 0, 12); // 1
    Atomics.load(ta, 0); // 12

    Atomics.isLockFree(1); // true
    Atomics.isLockFree(2); // true
    Atomics.isLockFree(3); // false
    Atomics.isLockFree(4); // true

    Atomics.or(ta, 0, 1); // 12
    Atomics.load(ta, 0); // 13

    Atomics.store(ta, 0, 12); // 12

    Atomics.sub(ta, 0, 2); // 12
    Atomics.load(ta, 0); // 10

    Atomics.xor(ta, 0, 1); // 10
    Atomics.load(ta, 0); // 11

    parentPort.postMessage((script).toUpper());
}

