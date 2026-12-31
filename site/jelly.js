import {
  BoxGeometry, Color, Mesh, MeshBasicMaterial, MeshPhysicalMaterial, NeutralToneMapping, PerspectiveCamera, PlaneGeometry, PMREMGenerator,
  Raycaster, Scene, ShaderMaterial, SRGBColorSpace, CanvasTexture, Vector2, Vector3, WebGLRenderer, Euler, Quaternion, Plane, Box3, Matrix4, Ray
} from 'three'
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js'

// One see-through jelly card. 100 CSS pixels are one unit, so the page and the scene share a ruler.
const PX = 100
const HALF = new Vector3(2.35, 1.45, 0.46)
const ROUND = 0.32
const CLIMB = 0.11
const BEHIND = -1.5 // where the headline stands

// How the body can bend. Each shape is a weight over the body, moved by its own spring: stretch and shear along
// x, y and z, bow along x and y, twist, and a soft pull around the spot being held.
const SHAPES = 7
const PULL = 6
const RATE = [15, 17, 17, 22, 24, 21, 19] // how fast each rings, in radians a second
const LIMIT = [0.75, 0.6, 0.35, 0.5, 0.4, 0.4, 0.6] // the most each may move, in units

const DEFORM = /* glsl */`
  uniform vec3 uMove[${SHAPES}];
  uniform vec3 uHalf;
  uniform vec3 uHeld;
  vec3 jelly(vec3 p, inout vec3 n) {
    vec3 s = p / uHalf, away = p - uHeld;
    float pull = exp(-dot(away, away) / 1.1);
    vec3 moved = p + uMove[0] * s.x + uMove[1] * s.y + uMove[2] * s.z + uMove[3] * (s.x * s.x - 0.33) + uMove[4] * (s.y * s.y - 0.33) + uMove[5] * s.x * s.y + uMove[6] * pull;
    vec3 dx = uMove[0] + uMove[3] * 2.0 * s.x + uMove[5] * s.y, dy = uMove[1] + uMove[4] * 2.0 * s.y + uMove[5] * s.x;
    vec3 dp = away * (-2.0 / 1.1) * pull;
    mat3 slope = mat3(1.0) + mat3(dx / uHalf.x + uMove[6] * dp.x, dy / uHalf.y + uMove[6] * dp.y, uMove[2] / uHalf.z + uMove[6] * dp.z);
    n = normalize(transpose(inverse(slope)) * n);
    return moved;
  }`

const weights = (p, held) => {
  const [x, y, z] = [p.x / HALF.x, p.y / HALF.y, p.z / HALF.z]
  return [x, y, z, x * x - 0.33, y * y - 0.33, x * y, Math.exp(-p.distanceToSquared(held) / 1.1)]
}

// A box with every edge rounded, and enough points in its flat parts to bend
function slab() {
  const box = new BoxGeometry(HALF.x * 2, HALF.y * 2, HALF.z * 2, 72, 48, 16)
  box.deleteAttribute('uv')
  box.deleteAttribute('normal')
  const geometry = mergeVertices(box)
  const core = HALF.clone().subScalar(ROUND)
  const point = new Vector3(), inner = new Vector3(), at = geometry.attributes.position
  for (let i = 0; i < at.count; i++) {
    point.fromBufferAttribute(at, i)
    inner.copy(point).clamp(core.clone().negate(), core)
    point.sub(inner).normalize().multiplyScalar(ROUND).add(inner)
    // Plump in the middle, like something turned out of a mould
    point.z *= 1 + 0.32 * Math.max(0, 1 - (point.x / HALF.x) ** 2) * Math.max(0, 1 - (point.y / HALF.y) ** 2)
    at.setXYZ(i, point.x, point.y, point.z)
  }
  geometry.computeVertexNormals()
  return geometry
}

// Soft boxes in a pale room: they are what you see shining on it
function room(renderer) {
  const scene = new Scene()
  const add = (size, at, light) => {
    const mesh = new Mesh(new BoxGeometry(...size), new MeshBasicMaterial({ color: new Color(light, light, light), side: size[0] > 15 ? 1 : 0 }))
    mesh.position.set(...at)
    mesh.lookAt(0, 0, 0)
    scene.add(mesh)
  }
  add([20, 20, 20], [0, 0, 0.001], 0.42)
  add([7, 2.2, 0.1], [-3, 7.5, 4], 9)
  add([1.2, 7, 0.1], [-8, 1.5, 4], 7)
  add([1, 5, 0.1], [8, 2, 2], 5)
  add([8, 1, 0.1], [2, -7, 3], 2.5)
  add([3.4, 2.4, 0.1], [-6.6, 5.2, 6.5], 2.2)
  const maker = new PMREMGenerator(renderer)
  const texture = maker.fromScene(scene, 0.015).texture
  maker.dispose()
  return texture
}

// The card set inside it, as one white shape: its colour depends on the flavour
function cardArt(ratio, [first, second]) {
  const canvas = document.createElement('canvas')
  const [w, h] = [HALF.x * 2 * PX, HALF.y * 2 * PX]
  canvas.width = w * ratio
  canvas.height = h * ratio
  const pen = canvas.getContext('2d')
  pen.scale(ratio, ratio)
  const pill = (text, x, y) => {
    pen.font = '500 19px "Instrument Sans", sans-serif'
    const wide = pen.measureText(text).width + 26
    pen.beginPath()
    pen.roundRect(x, y, wide, 34, 9)
    pen.fill()
    pen.globalCompositeOperation = 'destination-out'
    pen.textBaseline = 'middle'
    pen.fillText(text, x + 13, y + 18)
    pen.globalCompositeOperation = 'source-over'
  }
  pen.fillStyle = pen.strokeStyle = '#fff'
  pill('Do first', 76, 219)
  pen.font = '900 56px "Schibsted Grotesk", sans-serif'
  pen.letterSpacing = '-1.6px'
  pen.textBaseline = 'alphabetic'
  pen.fillText(first, 74, 153)
  pen.fillText(second, 74, 202)
  pen.letterSpacing = '0px'
  pen.font = '500 21px "Instrument Sans", sans-serif'
  pen.lineWidth = 2.6
  pen.lineCap = pen.lineJoin = 'round'
  pen.stroke(new Path2D('M196 236l6 6 12-14'))
  pen.fillText('2 of 3', 222, 243)
  return new CanvasTexture(canvas)
}

// Draws the page's own headline, exactly where the page put it, so the jelly has something to bend
function drawWords(canvas, stage, heading, ratio) {
  const area = stage.getBoundingClientRect()
  const style = getComputedStyle(heading)
  canvas.width = Math.round(area.width * ratio)
  canvas.height = Math.round(area.height * ratio)
  const pen = canvas.getContext('2d')
  pen.scale(ratio, ratio)
  pen.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`
  pen.letterSpacing = style.letterSpacing
  pen.textBaseline = 'alphabetic'
  const { fontBoundingBoxAscent: up, fontBoundingBoxDescent: down } = pen.measureText('H')
  const range = document.createRange()
  let end = null
  const walker = document.createTreeWalker(heading, NodeFilter.SHOW_TEXT)
  for (let node = walker.nextNode(); node; node = walker.nextNode()) {
    for (const word of node.data.matchAll(/\S+/g)) {
      range.setStart(node, word.index)
      range.setEnd(node, word.index + word[0].length)
      const box = end = range.getBoundingClientRect()
      pen.fillText(word[0], box.left - area.left, box.top - area.top + (box.height + up - down) / 2)
    }
  }
  return end // the last word
}

export function createJelly({ stage, canvas, heading, spot, calm, onLost }) {
  const renderer = new WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
  renderer.toneMapping = NeutralToneMapping
  const small = matchMedia('(max-width: 700px)').matches
  const ratio = Math.min(devicePixelRatio, small ? 1.75 : 2)
  renderer.setPixelRatio(ratio)
  renderer.transmissionResolutionScale = small ? 0.75 : 1

  const scene = new Scene()
  scene.environment = room(renderer)
  const camera = new PerspectiveCamera(24, 1, 0.1, 200)

  const shape = { uMove: { value: Array.from({ length: SHAPES }, () => new Vector3()) }, uHalf: { value: HALF }, uHeld: { value: new Vector3() }, uGlow: { value: new Color() } }
  const soften = (material, key) => {
    material.onBeforeCompile = (shader) => {
      Object.assign(shader.uniforms, shape)
      shader.vertexShader = shader.vertexShader
        .replace('#include <common>', `#include <common>\n${DEFORM}`)
        .replace('#include <beginnormal_vertex>', 'vec3 objectNormal = normal; vec3 jellied = jelly(position, objectNormal);')
        .replace('#include <begin_vertex>', key === 'body' ? 'vec3 transformed = jellied;' : 'vec3 unused = vec3(0.0, 0.0, 1.0); vec3 transformed = jelly(position, unused);')
      // Light scatters about inside, so it glows with its own colour, most of all where it is seen edge on
      shader.fragmentShader = shader.fragmentShader
        .replace('#include <common>', '#include <common>\nuniform vec3 uGlow;')
        .replace('#include <transmission_fragment>', `#include <transmission_fragment>
          #ifdef USE_TRANSMISSION
            float grazing = 1.0 - abs(dot(normal, normalize(vViewPosition)));
            float lit = smoothstep(0.015, 0.12, max(totalDiffuse.r, max(totalDiffuse.g, totalDiffuse.b))); // print behind it stays dark
            totalDiffuse = totalDiffuse * 1.05 + uGlow * (0.26 * lit + 0.55 * grazing * grazing * mix(0.12, 1.0, lit));
          #endif`)
    }
    material.customProgramCacheKey = () => `jelly-${key}`
    return material
  }

  const body = new Mesh(slab(), soften(new MeshPhysicalMaterial({
    transmission: 1, roughness: 0, ior: 1.24, thickness: 0.42, attenuationDistance: 2.1, dispersion: 0.25, clearcoat: 1, clearcoatRoughness: 0.03, specularIntensity: 1
  }), 'body'))
  body.frustumCulled = false

  const art = cardArt(2, calm ? ['Book', 'the van'] : ['Go on,', 'grab me'])
  art.colorSpace = SRGBColorSpace
  art.anisotropy = 8
  const card = new Mesh(new PlaneGeometry(HALF.x * 2, HALF.y * 2, 32, 20), soften(new MeshBasicMaterial({ map: art, transparent: true, opacity: 0.88, depthTest: false, depthWrite: false, toneMapped: false }), 'card'))
  card.frustumCulled = false
  card.position.z = 0.05
  body.add(card)
  scene.add(body)

  // The coloured page behind it, with the headline and the light that falls through the jelly
  const words = document.createElement('canvas')
  const wordsMap = new CanvasTexture(words)
  const back = {
    uWords: { value: wordsMap }, uField: { value: new Color() }, uJelly: { value: new Color() }, uInk: { value: new Color('#0c1c16') },
    uAt: { value: new Vector2() }, uTurn: { value: 0 }, uSize: { value: new Vector2() }, uFar: { value: 0 }, uView: { value: new Vector2() }
  }
  const wall = new Mesh(new PlaneGeometry(1, 1), new ShaderMaterial({
    uniforms: back,
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: /* glsl */`
      varying vec2 vUv;
      uniform sampler2D uWords; uniform vec3 uField, uJelly, uInk; uniform vec2 uAt, uSize, uView; uniform float uTurn, uFar;
      float box(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
      void main() {
        vec2 p = (vUv - 0.5) * uView - uAt;
        float c = cos(uTurn), s = sin(uTurn);
        p = mat2(c, -s, s, c) * p;
        float d = box(p, uSize, 0.5);
        float shade = 1.0 - smoothstep(-0.7, 0.9 + uFar, d);
        float glow = (1.0 - smoothstep(-1.5, 0.1, d)) * 0.55;
        vec3 color = mix(uField, pow(uField, vec3(1.7)) * 0.8, shade * 0.75);
        color = mix(color, uJelly, glow * shade * 0.6);
        gl_FragColor = vec4(mix(color, uInk, texture2D(uWords, vUv).a), 1.0);
        #include <colorspace_fragment>
      }`
  }))
  wall.position.z = BEHIND
  scene.add(wall)

  // --- The body: where it is, how it is turned, and how it is bent ---
  const home = new Vector3()
  const place = new Vector3(), speed = new Vector3()
  const turn = new Vector3(), spin = new Vector3()
  const rest = new Vector3(-0.3, -0.34, 0.01), lean = new Vector3()
  const bend = Array.from({ length: SHAPES }, () => new Vector3()), bendSpeed = Array.from({ length: SHAPES }, () => new Vector3())
  let size = 1
  let held = null // { at: the spot on the body, to: where the pointer is }
  const force = new Vector3(), arm = new Vector3(), tmp = new Vector3(), pose = new Quaternion(), euler = new Euler()

  const soft = (value, limit) => limit * Math.tanh(value / limit)
  const pushAt = (spot, push) => {
    speed.add(push)
    weights(spot, shape.uHeld.value).forEach((weight, i) => bendSpeed[i].addScaledVector(push, weight * 0.8))
    arm.copy(spot).applyQuaternion(pose)
    spin.addScaledVector(tmp.crossVectors(arm, push), 0.16)
  }

  const settleShape = () => {
    bend.forEach((move, i) => shape.uMove.value[i].set(soft(move.x, LIMIT[i]), soft(move.y, LIMIT[i]), soft(move.z, LIMIT[i])))
    // Pulled one way, it gets thinner the others
    const [x, y, z] = shape.uMove.value
    const wide = x.x / HALF.x, tall = y.y / HALF.y
    x.x -= tall * 0.45 * HALF.x
    y.y -= wide * 0.45 * HALF.y
    z.z -= (wide + tall) * 0.4 * HALF.z
    euler.set(soft(turn.x, 1), soft(turn.y, 1), soft(turn.z, 0.9))
    pose.setFromEuler(euler)
    body.quaternion.copy(pose)
    body.position.copy(place)
    body.scale.setScalar(size)
  }

  const spotNow = (spot, out) => {
    out.copy(spot)
    const share = weights(spot, shape.uHeld.value)
    shape.uMove.value.forEach((move, i) => out.addScaledVector(move, share[i]))
    return out.multiplyScalar(size).applyQuaternion(pose).add(place)
  }

  const step = (dt) => {
    force.set(0, 0, 0)
    if (held) {
      force.subVectors(held.to, spotNow(held.at, tmp)).multiplyScalar(230).clampLength(0, 900)
      const share = weights(held.at, shape.uHeld.value)
      for (let i = 0; i < SHAPES; i++) bendSpeed[i].addScaledVector(force, share[i] * 0.62 * dt)
      arm.copy(held.at).multiplyScalar(size).applyQuaternion(pose)
      spin.addScaledVector(tmp.crossVectors(arm, force), 0.22 * dt)
    }
    const [pull, drag] = held ? [9, 15] : [46, 5.2]
    speed.addScaledVector(force, dt).addScaledVector(tmp.subVectors(home, place), pull * dt).multiplyScalar(Math.exp(-drag * dt))
    place.addScaledVector(speed, dt)
    tmp.copy(rest).add(lean).sub(turn)
    spin.addScaledVector(tmp, 70 * dt).multiplyScalar(Math.exp(-4.2 * dt))
    turn.addScaledVector(spin, dt)
    for (let i = 0; i < SHAPES; i++) {
      bendSpeed[i].addScaledVector(bend[i], -RATE[i] * RATE[i] * dt).multiplyScalar(Math.exp(-RATE[i] * 0.17 * dt))
      bend[i].addScaledVector(bendSpeed[i], dt)
    }
    settleShape()
  }

  const moving = () => held || speed.lengthSq() > 1e-5 || spin.lengthSq() > 1e-5 || bendSpeed.some((v) => v.lengthSq() > 1e-4) || place.distanceToSquared(home) > 1e-5

  const draw = () => {
    back.uAt.value.set(place.x + 0.25, place.y - 0.55)
    back.uTurn.value = -turn.z
    back.uSize.value.set((HALF.x + shape.uMove.value[0].x) * size * 0.93, (HALF.y + shape.uMove.value[1].y) * size * 0.93)
    back.uFar.value = Math.max(0, place.z) * 0.4
    renderer.render(scene, camera)
  }

  // It only runs while something moves and can be seen
  let frame = 0, last = 0, seen = true, slow = 0
  const tick = (now) => {
    const passed = Math.min((now - last) / 1000, 0.05)
    // A machine that can't keep up sees less sharply through the jelly, then a little less sharply overall.
    // Phones saving power hold a steady 33ms, and that is fine.
    slow = now - last > 40 ? slow + 1 : Math.max(0, slow - 1)
    if (slow > 12) {
      slow = 0
      if (renderer.transmissionResolutionScale > 0.5) renderer.transmissionResolutionScale = 0.5
      else renderer.setPixelRatio(Math.min(renderer.getPixelRatio(), 1.5))
    }
    last = now
    for (let left = passed; left > 0; left -= 1 / 300) step(Math.min(left, 1 / 300))
    draw()
    frame = seen && moving() ? requestAnimationFrame(tick) : 0
  }
  const wake = () => {
    if (calm) return draw()
    if (frame || !seen) return
    last = performance.now()
    frame = requestAnimationFrame(tick)
  }

  const layout = () => {
    const area = stage.getBoundingClientRect()
    renderer.setSize(area.width, area.height, false)
    const [w, h] = [area.width / PX, area.height / PX]
    camera.aspect = w / h
    camera.position.z = h / 2 / Math.tan((camera.fov * Math.PI) / 360)
    camera.updateProjectionMatrix()
    // Further away looks smaller, so the wall is that much bigger and the headline lands on its own pixels
    const grow = (camera.position.z - BEHIND) / camera.position.z
    wall.scale.set(w * grow, h * grow, 1)
    back.uView.value.set(w, h)
    const word = drawWords(words, stage, heading, ratio)
    wordsMap.dispose()
    wordsMap.needsUpdate = true
    const mark = spot.getBoundingClientRect()
    // It rests over the last word of the headline, so you can see straight away that you can see through it.
    // Its corner falls in the space before the word, and the bright line along its top falls above the letters.
    // Its top edge climbs to the right, by about CLIMB for each step across.
    const wrapped = word.left - heading.getBoundingClientRect().left < word.height
    const wide = (mark.width / (HALF.x * 2 * PX)) * 0.96
    const middle = wrapped ? mark.left + mark.width / 2 : Math.min(mark.left + mark.width / 2, word.left - word.height * 0.2 + HALF.x * wide * PX)
    // Where the headline wraps, the letters are too small to read through it, so it only touches them.
    const cover = wrapped ? 0.2 : 1.17
    const over = word.bottom - word.height * cover + (word.right - word.height * 0.4 - middle) * CLIMB
    // On a short screen the words and button come between them
    const edge = mark.top > word.bottom + word.height * 1.5 ? mark.top + 24 : over
    size = Math.min(wide, (mark.bottom - edge) / ((HALF.y * 2 + HALF.x * CLIMB) * PX))
    // The renderer thins a smaller body, so its colour has to gather sooner to look the same
    body.material.attenuationDistance = 0.52 * size
    const before = home.clone()
    home.set((middle - area.left) / PX - w / 2, h / 2 - (edge - area.top) / PX - HALF.y * size, 0)
    place.add(home).sub(before)
  }

  // --- The pointer ---
  const caster = new Raycaster()
  const plane = new Plane(new Vector3(0, 0, 1))
  const aim = (event) => {
    const area = canvas.getBoundingClientRect()
    caster.setFromCamera(new Vector2(((event.clientX - area.left) / area.width) * 2 - 1, 1 - ((event.clientY - area.top) / area.height) * 2), camera)
    return caster.ray
  }
  const bounds = new Box3(HALF.clone().negate(), HALF.clone()), inside = new Matrix4(), localRay = new Ray()
  const touch = (event) => {
    body.updateMatrixWorld()
    localRay.copy(aim(event)).applyMatrix4(inside.copy(body.matrixWorld).invert())
    return localRay.intersectBox(bounds, new Vector3())
  }
  const reach = (event) => aim(event).intersectPlane(plane, held.to)

  const onDown = (event) => {
    if (event.button) return
    const at = touch(event)
    if (!at) return
    canvas.setPointerCapture(event.pointerId)
    bend[PULL].set(0, 0, 0)
    bendSpeed[PULL].set(0, 0, 0)
    shape.uHeld.value.copy(at)
    held = { at, to: new Vector3() }
    plane.constant = -spotNow(at, tmp).z
    reach(event)
    pushAt(at, tmp.set(0, 0, -5).clone())
    canvas.style.cursor = 'grabbing'
    wake()
  }
  const onMove = (event) => {
    if (held) return reach(event)
    canvas.style.cursor = touch(event) ? 'grab' : ''
    const area = canvas.getBoundingClientRect()
    lean.set(((event.clientY - area.top) / area.height - 0.5) * 0.22, ((event.clientX - area.left) / area.width - 0.5) * 0.4, 0)
    if (event.pointerType === 'mouse') wake()
  }
  const onUp = () => {
    held = null
    canvas.style.cursor = ''
    wake()
  }
  if (!calm) {
    canvas.addEventListener('pointerdown', onDown)
    // The canvas has touch-action: pan-y. A finger moving up or down scrolls the page, and any other way takes the jelly along.
    stage.addEventListener('pointermove', onMove)
    canvas.addEventListener('pointerup', onUp)
    canvas.addEventListener('pointercancel', onUp)
  }

  const flavour = (jelly, field, print) => {
    card.material.color.set(print)
    body.material.attenuationColor.set(jelly)
    shape.uGlow.value.set(jelly)
    back.uJelly.value.set(jelly)
    back.uField.value.set(field)
  }

  layout()
  turn.copy(rest)
  place.copy(home)
  if (!calm) {
    // The flat card that held its place comes alive where it is
    pushAt(new Vector3(HALF.x * 0.6, HALF.y * 0.6, HALF.z), new Vector3(-2, 5, 4))
  }
  settleShape()
  new ResizeObserver(() => { layout(); settleShape(); draw(); wake() }).observe(stage)
  new IntersectionObserver(([entry]) => { seen = entry.isIntersecting; if (seen) wake() }).observe(stage)

  // If the graphics card drops out, the page's own headline comes back until it returns
  canvas.addEventListener('webglcontextlost', () => { cancelAnimationFrame(frame); frame = 0; onLost(true) })
  canvas.addEventListener('webglcontextrestored', () => {
    scene.environment = room(renderer)
    wordsMap.needsUpdate = art.needsUpdate = true
    draw()
    onLost(false)
    wake()
  })

  return {
    start: wake,
    pour(...colours) {
      flavour(...colours)
      if (!calm) pushAt(new Vector3(-HALF.x * 0.8, HALF.y * 0.7, HALF.z), new Vector3(3, -7, -5))
      wake()
    },
    flavour
  }
}
