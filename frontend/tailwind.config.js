/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,jsx}'],
  theme: {
    extend: {
      colors: {
        hostel: {
          blue: '#315eea',
          ink: '#17243a',
          canvas: '#f6f8fb',
        },
      },
    },
  },
  plugins: [],
};
