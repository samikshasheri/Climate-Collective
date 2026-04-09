export function createOptions(data) {
    const arr = data.map(data => ({ label: data, value: data }))
    return arr;
}