export function processCountryStatePicklists(data) {
    // Country
    const countryFieldInfo = data.picklistFieldValues.Geographic_Scope__CountryCode__s;

    const countryOptions = countryFieldInfo.values.map(v => ({
        label: v.label,
        value: v.value
    }));

    // State (dependent)
    const stateFieldInfo = data.picklistFieldValues.Geographic_Scope__StateCode__s;

    const controllerValues = stateFieldInfo.controllerValues;
    let countryToStatesMap = {};

    stateFieldInfo.values.forEach(state => {
        // validFor is already an array of controller value indices
        if (state.validFor && Array.isArray(state.validFor)) {
            state.validFor.forEach(controllerIndex => {
                // Find the country code that has this controller index
                const countryValue = Object.keys(controllerValues).find(
                    key => controllerValues[key] === controllerIndex
                );

                if (countryValue) {
                    if (!countryToStatesMap[countryValue]) {
                        countryToStatesMap[countryValue] = [];
                    }

                    countryToStatesMap[countryValue].push({
                        label: state.label,
                        value: state.value
                    });
                }
            });
        }
    });

    return {
        countryOptions,
        countryToStatesMap
    };
}

export function handleCountryChange(value, countryToStatesMap) {
    const selectedCountry = value;
    let stateOptions = [];
    let isStateDisabled = false;

    if (selectedCountry && countryToStatesMap[selectedCountry]) {
        stateOptions = countryToStatesMap[selectedCountry];
        isStateDisabled = false;
    } else {
        stateOptions = [];
        isStateDisabled = true;
    }

    return {
        selectedCountry,
        stateOptions,
        isStateDisabled
    };
}