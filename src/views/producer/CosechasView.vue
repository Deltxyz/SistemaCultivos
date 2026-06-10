<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto, Cultivo, CosechaPublicada } from '../../lib/types'

const cosechas = ref<CosechaPublicada[]>([])
const biohuertos = ref<Biohuerto[]>([])
const cultivos = ref<Cultivo[]>([])
const loading = ref(true)
const showModal = ref(false)
const editingId = ref<string | null>(null)
const saving = ref(false)
const error = ref('')

const defaultForm = () => ({
  biohuerto_id: '', cultivo_id: '', producto: '', descripcion: '',
  cantidad: '', unidad: 'kg', precio_referencial: '', fecha_cosecha: '',
  foto_url: '', contacto: '', disponible: true,
})
const form = ref(defaultForm())

async function load() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return
  loading.value = true
    const [ch, bh, cv] = await Promise.all([
      supabase
    .from('cosechas_publicadas')
    .select('*')
    .eq('user_id', user.id)
    .order('created_at', { ascending: false }),
    supabase.from('biohuertos').select('id, nombre').eq('activo', true),
    supabase.from('cultivos').select('id, especie, biohuerto_id').eq('activo', true),
  ])
  cosechas.value = (ch.data ?? []) as CosechaPublicada[]
  biohuertos.value = (bh.data ?? []) as Biohuerto[]
  cultivos.value = (cv.data ?? []) as Cultivo[]
  loading.value = false
}

function openCreate() {
  editingId.value = null
  form.value = defaultForm()
  if (biohuertos.value.length === 1) form.value.biohuerto_id = biohuertos.value[0].id
  form.value.fecha_cosecha = new Date().toISOString().slice(0, 10)
  showModal.value = true; error.value = ''
}

function openEdit(c: CosechaPublicada) {
  editingId.value = c.id
  form.value = {
    biohuerto_id: c.biohuerto_id ?? '',
    cultivo_id: c.cultivo_id ?? '',
    producto: c.producto,
    descripcion: c.descripcion,
    cantidad: String(c.cantidad),
    unidad: c.unidad,
    precio_referencial: String(c.precio_referencial ?? ''),
    fecha_cosecha: c.fecha_cosecha,
    foto_url: c.foto_url,
    contacto: c.contacto,
    disponible: c.disponible,
  }
  showModal.value = true; error.value = ''
}

async function save() {
  if (!form.value.producto.trim() || !form.value.cantidad || !form.value.fecha_cosecha) {
    error.value = 'Producto, cantidad y fecha de cosecha son obligatorios.'; return
  }
  saving.value = true; error.value = ''
  const payload = {
    biohuerto_id: form.value.biohuerto_id || null,
    cultivo_id: form.value.cultivo_id || null,
    producto: form.value.producto.trim(),
    descripcion: form.value.descripcion.trim(),
    cantidad: Number(form.value.cantidad),
    unidad: form.value.unidad,
    precio_referencial: form.value.precio_referencial ? Number(form.value.precio_referencial) : null,
    fecha_cosecha: form.value.fecha_cosecha,
    foto_url: form.value.foto_url.trim(),
    contacto: form.value.contacto.trim(),
    disponible: form.value.disponible,
    updated_at: new Date().toISOString(),
  }
  try {
    if (editingId.value) {
      const { error: e } = await supabase.from('cosechas_publicadas').update(payload).eq('id', editingId.value)
      if (e) throw e
    } else {
      const { error: e } = await supabase.from('cosechas_publicadas').insert(payload)
      if (e) throw e
    }
    showModal.value = false; await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { saving.value = false }
}

async function toggleDisponible(c: CosechaPublicada) {
  await supabase.from('cosechas_publicadas').update({ disponible: !c.disponible }).eq('id', c.id)
  await load()
}

async function deleteItem(id: string) {
  if (!confirm('¿Eliminar esta cosecha publicada?')) return
  await supabase.from('cosechas_publicadas').delete().eq('id', id)
  await load()
}

function formatDate(d: string) {
  return new Date(d + 'T00:00:00').toLocaleDateString('es-PE', { day: '2-digit', month: 'short', year: 'numeric' })
}

onMounted(load)
</script>

<template>
  <div>
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">Cosechas Publicadas</h1>
        <p class="page-subtitle">Conecta tu producción con compradores</p>
      </div>
      <button class="btn-primary" @click="openCreate">+ Publicar cosecha</button>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">🥬</div><div class="text-sm">Cargando...</div></div>
    </div>

    <div v-else-if="cosechas.length === 0" class="empty-state">
      <div class="empty-icon">🥬</div>
      <div class="empty-title">Sin cosechas publicadas</div>
      <div class="empty-desc mb-4">Publica tus cosechas para que los compradores puedan encontrarlas.</div>
      <button class="btn-primary" @click="openCreate">Publicar cosecha</button>
    </div>

    <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
      <div v-for="c in cosechas" :key="c.id" class="card hover:shadow-md transition-shadow">
        <div class="relative">
          <div class="h-40 bg-gradient-to-br from-primary-100 to-green-100 flex items-center justify-center overflow-hidden rounded-t-xl">
            <img v-if="c.foto_url" :src="c.foto_url" :alt="c.producto" class="w-full h-full object-cover" />
            <span v-else class="text-5xl">🥬</span>
          </div>
          <span
            class="absolute top-2 right-2 badge"
            :class="c.disponible ? 'badge-green' : 'badge-gray'"
          >
            {{ c.disponible ? 'Disponible' : 'No disponible' }}
          </span>
        </div>
        <div class="p-4">
          <h3 class="font-semibold text-gray-900 text-sm mb-1">{{ c.producto }}</h3>
          <div class="flex items-center gap-3 text-xs text-gray-500 mb-2">
            <span>📦 {{ c.cantidad }} {{ c.unidad }}</span>
            <span>📅 {{ formatDate(c.fecha_cosecha) }}</span>
          </div>
          <div v-if="c.precio_referencial" class="text-base font-bold text-primary-600 mb-2">
            S/ {{ c.precio_referencial.toFixed(2) }} / {{ c.unidad }}
          </div>
          <div v-if="c.descripcion" class="text-xs text-gray-500 line-clamp-2 mb-2">{{ c.descripcion }}</div>
          <div v-if="c.contacto" class="text-xs text-gray-400">📞 {{ c.contacto }}</div>
        </div>
        <div class="border-t border-gray-100 px-4 py-3 flex gap-2">
          <button class="btn-secondary btn-sm flex-1" @click="openEdit(c)">Editar</button>
          <button class="btn-secondary btn-sm flex-1" @click="toggleDisponible(c)">
            {{ c.disponible ? 'Ocultar' : 'Publicar' }}
          </button>
          <button class="btn btn-sm text-red-500 hover:text-red-700 hover:bg-red-50" @click="deleteItem(c.id)">✕</button>
        </div>
      </div>
    </div>

    <!-- Modal -->
    <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
      <div class="modal modal-lg">
        <div class="modal-header">
          <h3 class="section-title">{{ editingId ? 'Editar cosecha' : 'Publicar cosecha' }}</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Biohuerto</label>
              <select v-model="form.biohuerto_id" class="input">
                <option value="">Selecciona...</option>
                <option v-for="b in biohuertos" :key="b.id" :value="b.id">{{ b.nombre }}</option>
              </select>
            </div>
            <div class="form-group">
              <label class="label">Cultivo asociado</label>
              <select v-model="form.cultivo_id" class="input">
                <option value="">Sin cultivo</option>
                <option v-for="cv in cultivos" :key="cv.id" :value="cv.id">{{ cv.especie }}</option>
              </select>
            </div>
          </div>
          <div class="form-group">
            <label class="label">Producto *</label>
            <input v-model="form.producto" type="text" class="input" placeholder="Ej. Lechuga orgánica, Tomates cherry..." />
          </div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Cantidad *</label>
              <div class="flex gap-2">
                <input v-model="form.cantidad" type="number" class="input" placeholder="0" min="0" step="0.1" />
                <select v-model="form.unidad" class="input w-28">
                  <option>kg</option><option>g</option><option>unidades</option><option>atados</option><option>cajas</option><option>litros</option>
                </select>
              </div>
            </div>
            <div class="form-group">
              <label class="label">Precio referencial (S/)</label>
              <input v-model="form.precio_referencial" type="number" class="input" placeholder="0.00" min="0" step="0.01" />
            </div>
          </div>
          <div class="form-group">
            <label class="label">Fecha de cosecha *</label>
            <input v-model="form.fecha_cosecha" type="date" class="input" />
          </div>
          <div class="form-group">
            <label class="label">Descripción del producto</label>
            <textarea v-model="form.descripcion" class="input" rows="2" placeholder="Características, método de cultivo, frescura..."></textarea>
          </div>
          <div class="form-group">
            <label class="label">Foto del producto (URL)</label>
            <input v-model="form.foto_url" type="url" class="input" placeholder="https://..." />
            <div v-if="form.foto_url" class="mt-2 rounded-lg overflow-hidden h-24 w-32">
              <img :src="form.foto_url" alt="Vista previa" class="w-full h-full object-cover" />
            </div>
          </div>
          <div class="form-group">
            <label class="label">Medio de contacto</label>
            <input v-model="form.contacto" type="text" class="input" placeholder="WhatsApp: 999999999 / Correo: tu@email.com" />
          </div>
          <div class="flex items-center gap-2">
            <input id="disponible" v-model="form.disponible" type="checkbox" class="rounded" />
            <label for="disponible" class="text-sm text-gray-700">Publicar como disponible para compradores</label>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="save">{{ saving ? 'Publicando...' : 'Publicar cosecha' }}</button>
        </div>
      </div>
    </div>
  </div>
</template>
