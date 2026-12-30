import * as esbuild from 'esbuild'
import Vue from 'unplugin-vue/esbuild'

const options = {
  entryPoints: ['app/javascript/application.js', 'app/javascript/landing.js'],
  bundle: true,
  minify: true,
  splitting: true, // the 3D library only loads on the landing page, after the words
  sourcemap: true,
  format: 'esm',
  outdir: 'app/assets/builds',
  publicPath: '/assets',
  chunkNames: '[name]-[hash].digested',
  assetNames: '[name]-[hash].digested',
  loader: { '.woff': 'file', '.woff2': 'file', '.ttf': 'file', '.eot': 'file' },
  define: {
    'process.env.NODE_ENV': '"production"',
    __VUE_OPTIONS_API__: 'true',
    __VUE_PROD_DEVTOOLS__: 'false',
    __VUE_PROD_HYDRATION_MISMATCH_DETAILS__: 'false'
  },
  plugins: [Vue({ isProduction: true, sourceMap: false })]
}

if (process.argv.includes('--watch')) {
  await (await esbuild.context(options)).watch()
} else {
  await esbuild.build(options)
}
