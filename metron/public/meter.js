const hello = "Hello";
const world = "World";
const callHistory = [];

const identity = (strings, ...values) =>
    String.raw({ raw: strings }, ...values);

function tag(strings, ...values) {
    callHistory.push(strings);
    console.log("Cooked:", strings[0]);
    console.log("Raw:", strings.raw[0]);
    console.log("Full:".strings);
    // Return a freshly made object
    //return {};
    //return defualt identity
    return identity(strings, values);
}
function template(strings, ...keys) {
    return (...values) => {
        const dict = values[values.length - 1] || {};
        const result = [strings[0]];
        keys.forEach((key, i) => {
            const value = Number.isInteger(key) ? values[key] : dict[key];
            result.push(value, strings[i + 1]);
        });
        return result.join("");
    };
}

function metronome(strings, ...keys) {
    return (...values) => {
        const dict = values[values.length - 1] || {};
        const result = [strings[0]];
        keys.forEach((key, i) => {
            const value = Number.isInteger(key) ? values[key] : dict[key];
            result.push(value, strings[i + 1]);
        });
        result.join("")
        return `< meter title = ${title} min = ${min} max = ${max} low = ${low} high = ${high} optimum = ${optimum} value = ${value}> `;
    };
}

const t1Closure = template`${0}${1}${0} !`;
// const t1Closure = template(["","","","!"],0,1,0);
t1Closure("Y", "A"); // "YAY!"

const t2Closure = template`${0} ${"foo"} !`;
// const t2Closure = template([""," ","!"],0,"foo");
t2Closure("Hello", { foo: "World" }); // "Hello World!"

const t3Closure = template`I'm ${"name"}. I'm almost ${"age"} years old.`;
// const t3Closure = template(["I'm ", ". I'm almost ", " years old."], "name", "age");
t3Closure("foo", { name: "MDN", age: 30 }); // "I'm MDN. I'm almost 30 years old."
t3Closure({ name: "MDN", age: 30 }); // "I'm MDN. I'm almost 30 years old."



// Some formatters will format this literal's content as HTML

const metric = identity`label {
    padding - right: 10px;
    font - size: 1rem;
}
:root {
    background - color: rgba(0, 0, 0, 0.1);
}
`

const metron = template`< label for= "fuel" > Fuel level:</label >

<meter id="fuel" title="fuel" min="0" max="100" low="33" high="66" optimum="80" value="50">
  at 50/100
</meter>
<fieldset>
 <legend> <h2>
  How can we best reach you?
 </h2> </legend>
 <p> <label>
 <input type=radio checked name=declaration_definition>
  Ok(ay)
 </label> </p>
 <p> <label>
  <input type=radio name=declaration_definition>
  If
 </label> </p>
 <p> <label>
  <input type=radio name=declaration_definition>
  Done
 </label> </p>
</fieldset>
`


const doc = identity`< !doctype html >
    <html lang="en-US">
        <head>
            <title>${hello}</title>
            <style>${metric}</style>
        </head>
        <body>
            <h1>${hello} ${world.toLowerCase()}!</h1>
            ${metron`here`}
        </body>
    </html>
`

const alef = performance.now();
const min = 1;
const low = 10;
const optimal = 100;
const high = 1000;
const max = 10000;
const value = () => (performance.now() - alef) / 100.10;

const unit = document.createElement("article");

let n = 0;
let x = 0;

function animate() {
    n++;
    x += n;
    const current = (performance.now() - alef) / alef;
    const original = Promise.resolve(template`graph animation {
  alef -> ${alef}
  min -> ${min}
  low -> ${low}
  optimal -> ${optimal}
  high -> ${high}
  max -> ${max}
  value -> ${value}
}
`);
    const cast = Promise.resolve(original);
    function evaluateLiteral() {
        return tag`CURRENT: ${current} !`;
    }

    if (current < 1) {
        console.log({ alef, current });
        console.log(evaluateLiteral() === evaluateLiteral()); // false; each time `tag` is called, it returns a new object
        console.log(callHistory[0] === callHistory[1]) // true; all evaluations of the same tagged literal would pass in the same strings array
    } else console.log(identity`FINAL_CURRENT:\n${n + x} !\n${{ POST_CURRENT: current }} `);
    cast.then((casted) => {
        console.log({ alef, current, tag: tag`TAG CURRENT: ${casted`${current}`}` });
        console.log(`original === cast ? ${original === cast} `);
        //    element.style.opacity = current;
        requestAnimationFrame(animate);
    });
    // requestAnimationFrame(animate);

}


unit.innerHTML = doc;
document.querySelector("body").appendChild(unit);
requestAnimationFrame(animate);
document.addEventListener("DOMContentLoaded", () => {
    alert("DOMContentLoaded");
});

document.addEventListener("load", () => {
    alert("load");
});
/*
  The browser fires DOMContentLoaded when the shell HTML is parsed and load when its scripts, styles and images have arrived. Neither event knows about requests the app makes afterwards with fetch. Network-idle waits are a guess made by the automation library: no connections for 500 ms. A selector wait checks for the content itself, which is why it is the only condition that knows the page is done.

  Client-side routing adds a second trap. A pushState navigation does not fire load again, so code that clicks a link and then waits for a load event waits forever. Wait for an element of the new view instead.
*/
