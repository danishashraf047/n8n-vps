const { faker } = require('@faker-js/faker');
const bcrypt = require('bcrypt');
const axios = require('axios');
const { dummy } = require('dummy');
const _ = require('lodash');

const saltRounds = 10;
const inputItems = $input.all();

try {

    // ✅ Make API request ONCE (optimized)
    const apiResponse = await axios.get(
        'https://jsonplaceholder.typicode.com/todos/1'
    );

    const results = inputItems.map((item) => {

        // Generate password
        const plainPassword = faker.internet.password({ length: 12 });
        const hashedPassword = bcrypt.hashSync(plainPassword, saltRounds);

        // Dummy data
        const dummyPastDate = dummy.date.past();
        const dummyFloat = dummy.number.float();

        // Use lodash to safely merge objects
        const mergedData = _.merge({}, item.json, {
            fakeName: faker.person.fullName(),
            fakeEmail: faker.internet.email(),

            plainPassword, // ⚠️ Avoid storing in production
            hashedPassword,

            myNewField: 1,

            apiResult: apiResponse.data,

            dummyDate: dummyPastDate,
            dummyNumber: dummyFloat,

            // Example lodash utility usage
            generatedAt: _.now(),
            uniqueId: _.uniqueId('user_'),
        });

        return { json: mergedData };
    });

    return results;

} catch (error) {

    return inputItems.map(item => ({
        json: {
            ...item.json,
            error: true,
            message: error.message
        }
    }));
}