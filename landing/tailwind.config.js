/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    './app/**/*.{js,ts,jsx,tsx,mdx}',
    './components/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      colors: {
        background: '#F8F5EF', // Warm ivory
        surface: '#EDE6DA',    // Soft beige
        card: '#FFFEFA',       // Warm white
        primary: '#40382F',    // Dark warm brown
        secondary: '#918477',  // Muted taupe
        accent: '#82896F',     // Earthy sage
        accentLight: '#A4AA91',
        border: '#E5DED3',     // Subtle beige
      },
      fontFamily: {
        serif: ['Newsreader', 'Georgia', 'serif'],
        sans: ['Inter', '-apple-system', 'sans-serif'],
      },
    },
  },
  plugins: [],
};
