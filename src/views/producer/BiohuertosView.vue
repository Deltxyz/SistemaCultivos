<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Biohuerto } from '../../lib/types'

const biohuertos = ref<Biohuerto[]>([])
const loading = ref(true)
const showModal = ref(false)
const editingId = ref<string | null>(null)
const saving = ref(false)
const error = ref('')

const form = ref({
  nombre: '',
  codigo: '',
  ubicacion: '',
  area: '',
  descripcion: '',
  activo: true,
})

async function load() {
  loading.value = true
  const { data } = await supabase.from('biohuertos').select('*').order('created_at', { ascending: false })
  biohuertos.value = (data ?? []) as Biohuerto[]
  loading.value = false
}

function openCreate() {
  editingId.value = null
  form.value = { nombre: '', codigo: '', ubicacion: '', area: '', descripcion: '', activo: true }
  showModal.value = true
  error.value = ''
}

function openEdit(b: Biohuerto) {
  editingId.value = b.id
  form.value = { nombre: b.nombre, codigo: b.codigo, ubicacion: b.ubicacion, area: String(b.area ?? ''), descripcion: b.descripcion, activo: b.activo }
  showModal.value = true
  error.value = ''
}

async function save() {
  if (!form.value.nombre.trim()) { error.value = 'El nombre es obligatorio.'; return }
  saving.value = true; error.value = ''
  const payload = {
    nombre: form.value.nombre.trim(),
    codigo: form.value.codigo.trim(),
    ubicacion: form.value.ubicacion.trim(),
    area: form.value.area ? Number(form.value.area) : null,
    descripcion: form.value.descripcion.trim(),
    activo: form.value.activo,
    updated_at: new Date().toISOString(),
  }
  try {
    if (editingId.value) {
      const { error: e } = await supabase.from('biohuertos').update(payload).eq('id', editingId.value)
      if (e) throw e
    } else {
      const { error: e } = await supabase.from('biohuertos').insert(payload)
      if (e) throw e
    }
    showModal.value = false
    await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally {
    saving.value = false
  }
}

async function toggleActive(b: Biohuerto) {
  await supabase.from('biohuertos').update({ activo: !b.activo }).eq('id', b.id)
  await load()
}

onMounted(load)
</script>

<template>
  <div>
    <div class="page-header flex items-center justify-between">
      <div>
        <h1 class="page-title">Biohuertos</h1>
        <p class="page-subtitle">Gestiona tu ficha de biohuertos</p>
      </div>
      <button class="btn-primary" @click="openCreate">+ Nuevo biohuerto</button>
    </div>

    <div v-if="loading" class="flex justify-center py-16 text-gray-400">
      <div class="text-center"><div class="text-4xl mb-2">🌿</div><div class="text-sm">Cargando...</div></div>
    </div>

    <div v-else-if="biohuertos.length === 0" class="empty-state">
      <div class="empty-icon">🌿</div>
      <div class="empty-title">Aún no tienes biohuertos</div>
      <div class="empty-desc mb-4">Crea tu primer biohuerto para empezar a gestionar.</div>
      <button class="btn-primary" @click="openCreate">Crear biohuerto</button>
    </div>

    <div v-else class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
      <div v-for="b in biohuertos" :key="b.id" class="card hover:shadow-md transition-shadow">
        <div class="p-5">
          <div class="flex items-start justify-between mb-3">
            <div class="w-10 h-10 rounded-xl bg-primary-100 flex items-center justify-center text-xl flex-shrink-0">🌿</div>
            <span :class="b.activo ? 'badge-green' : 'badge-gray'">{{ b.activo ? 'Activo' : 'Inactivo' }}</span>
          </div>
          <h3 class="font-semibold text-gray-900 mb-1">{{ b.nombre }}</h3>
          <div v-if="b.codigo" class="text-xs text-gray-400 mb-2">Código: {{ b.codigo }}</div>
          <div class="space-y-1">
            <div v-if="b.ubicacion" class="flex items-center gap-2 text-xs text-gray-500">
              <span>📍</span><span class="truncate">{{ b.ubicacion }}</span>
            </div>
            <div v-if="b.area" class="flex items-center gap-2 text-xs text-gray-500">
              <span>📐</span><span>{{ b.area }} m²</span>
            </div>
          </div>
          <div v-if="b.descripcion" class="mt-2 text-xs text-gray-400 line-clamp-2">{{ b.descripcion }}</div>
        </div>
        <div class="border-t border-gray-100 px-5 py-3 flex gap-2">
          <button class="btn-secondary btn-sm flex-1" @click="openEdit(b)">Editar</button>
          <button class="btn-secondary btn-sm flex-1" @click="toggleActive(b)">
            {{ b.activo ? 'Desactivar' : 'Activar' }}
          </button>
        </div>
      </div>
    </div>

    <!-- Modal -->
    <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
      <div class="modal">
        <div class="modal-header">
          <h3 class="section-title">{{ editingId ? 'Editar biohuerto' : 'Nuevo biohuerto' }}</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div v-if="error" class="alert-error"><span>⚠️</span><span>{{ error }}</span></div>
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Nombre *</label>
              <input v-model="form.nombre" type="text" class="input" placeholder="Ej. Biohuerto La Esperanza" />
            </div>
            <div class="form-group">
              <label class="label">Código</label>
              <input v-model="form.codigo" type="text" class="input" placeholder="BH-001" />
            </div>
          </div>
          <div class="form-group">
            <label class="label">Ubicación de referencia</label>
            <input v-model="form.ubicacion" type="text" class="input" placeholder="Calle, barrio, distrito..." />
          </div>
          <div class="form-group">
            <label class="label">Área disponible (m²)</label>
            <input v-model="form.area" type="number" class="input" placeholder="25" min="0" step="0.01" />
          </div>
          <div class="form-group">
            <label class="label">Descripción</label>
            <textarea v-model="form.descripcion" class="input" rows="3" placeholder="Describe el biohuerto..."></textarea>
          </div>
          <div class="flex items-center gap-2">
            <input id="activo" v-model="form.activo" type="checkbox" class="rounded" />
            <label for="activo" class="text-sm text-gray-700">Biohuerto activo</label>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="saving" @click="save">
            {{ saving ? 'Guardando...' : 'Guardar' }}
          </button>
        </div>
      </div>
    </div>
  </div>
</template>
