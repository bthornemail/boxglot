const table = []
for (let i = 24; i < 37; i++) {
    const measuremwnt = ((2 ** 16 * 24 ** 16) * 41 ** i).toPrecision(100).split('.')[0];
    const sqrt = (Math.sqrt(12 ** 16 * 24 ** 16) * 41 ** i).toPrecision(100).split('.')[0];
    const log = [`(12^16 * 24^16) * 41^${i}`,
        measuremwnt,
        "#",
    measuremwnt.length,
        sqrt,
        "#",
    sqrt.length,
        "√"
    ]
    table.push(log);
}
console.table(table);
