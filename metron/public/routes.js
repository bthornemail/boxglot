// routes.js
// all available routes
async function createRoute(path, template) {
    if (!template) throw Error('no template');
    routes[path] = await template
    return routes[path];
}

async function home(name) {
    return await routes[name];
}
function about() {
    return routes["about"];
}
function product() {
    return routes["product"];
}
function error404() {
    return routes["error404"];
}
const routes = {
    '?about': () => {
        return about()
    },
    '?home': function() {
        return product()
    },
    '': async () => {
        return await home('')
    },
    '?category=jewelery': async () => {
        return await home('jewelery')
    },
    '?category=electronics': async () => {
        return await home('electronics')
    },
    '?category=men%27s%20clothing': async () => {
        return await home("men's clothing")
    },
    '?category=women%27s%20clothing': async () => {
        return await home("women's clothing")
    },
    404: () => {
        error404()
    },
}
export { routes, createRoute }; 
