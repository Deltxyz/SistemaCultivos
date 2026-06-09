<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { supabase } from '../../lib/supabase'
import type { Profile, UserRole } from '../../lib/types'

const loading = ref(true)
const users = ref<Profile[]>([])
const stats = ref({ total: 0, productores: 0, compradores: 0, admins: 0 })
const saving = ref<string | null>(null)
const error = ref('')
const search = ref('')
const filterRole = ref<string>('')
const showEditModal = ref(false)
const editingUser = ref<Profile | null>(null)

const editForm = ref<{
  nombre: string; apellidos: string; telefono: string; role: UserRole
}>({ nombre: '', apellidos: '', telefono: '', role: 'comprador' })

const filteredUsers = ref<Profile[]>([])

async function load() {
  loading.value = true
  const { data } = await supabase.from('profiles').select('*').order('created_at', { ascending: false })
  users.value = (data ?? []) as Profile[]
  filteredUsers.value = users.value
  stats.value = {
    total: users.value.length,
    productores: users.value.filter(u => u.role === 'productor').length,
    compradores: users.value.filter(u => u.role === 'comprador').length,
    admins: users.value.filter(u => u.role === 'admin').length,
  }
  loading.value = false
}

function applyFilter() {
  filteredUsers.value = users.value.filter(u => {
    const q = search.value.toLowerCase()
    if (q && !`${u.nombre} ${u.apellidos} ${u.dni}`.toLowerCase().includes(q)) return false
    if (filterRole.value && u.role !== filterRole.value) return false
    return true
  })
}

function openEdit(u: Profile) {
  editingUser.value = u
  editForm.value = { nombre: u.nombre, apellidos: u.apellidos, telefono: u.telefono, role: u.role }
  showEditModal.value = true
}

async function saveEdit() {
  if (!editingUser.value) return
  saving.value = editingUser.value.id
  try {
    const { error: e } = await supabase.from('profiles').update({
      nombre: editForm.value.nombre,
      apellidos: editForm.value.apellidos,
      telefono: editForm.value.telefono,
      role: editForm.value.role,
      updated_at: new Date().toISOString(),
    }).eq('id', editingUser.value.id)
    if (e) throw e
    showEditModal.value = false
    await load()
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : String(e)
  } finally { saving.value = null }
}

async function changeRole(id: string, role: UserRole) {
  saving.value = id
  await supabase.from('profiles').update({ role, updated_at: new Date().toISOString() }).eq('id', id)
  saving.value = null
  await load()
}

function roleLabel(r: string) {
  const l: Record<string, string> = { productor: 'Productor', comprador: 'Comprador', admin: 'Admin' }
  return l[r] ?? r
}
function roleBadgeClass(r: string) {
  if (r === 'admin') return 'badge-red'
  if (r === 'productor') return 'badge-green'
  return 'badge-blue'
}
function formatDate(d: string) {
  return new Date(d).toLocaleDateString('es-PE', { day: '2-digit', month: 'short', year: 'numeric' })
}

watch(search, applyFilter)
watch(filterRole, applyFilter)

import { watch } from 'vue'
onMounted(load)
</script>

<template>
  <div>
    <div class="page-header">
      <h1 class="page-title">Panel de Administración</h1>
      <p class="page-subtitle">Gestión de usuarios y roles del sistema</p>
    </div>

    <!-- Stats -->
    <div class="grid grid-cols-2 sm:grid-cols-4 gap-4 mb-6">
      <div class="card p-4 text-center">
        <div class="text-2xl mb-1">👥</div>
        <div class="text-2xl font-bold text-gray-900">{{ stats.total }}</div>
        <div class="text-xs text-gray-500">Total usuarios</div>
      </div>
      <div class="card p-4 text-center">
        <div class="text-2xl mb-1">🌿</div>
        <div class="text-2xl font-bold text-primary-600">{{ stats.productores }}</div>
        <div class="text-xs text-gray-500">Productores</div>
      </div>
      <div class="card p-4 text-center">
        <div class="text-2xl mb-1">🛒</div>
        <div class="text-2xl font-bold text-blue-600">{{ stats.compradores }}</div>
        <div class="text-xs text-gray-500">Compradores</div>
      </div>
      <div class="card p-4 text-center">
        <div class="text-2xl mb-1">⚙️</div>
        <div class="text-2xl font-bold text-red-600">{{ stats.admins }}</div>
        <div class="text-xs text-gray-500">Administradores</div>
      </div>
    </div>

    <div v-if="error" class="alert-error mb-4"><span>⚠️</span><span>{{ error }}</span></div>

    <!-- Users table -->
    <div class="card">
      <div class="card-header">
        <h3 class="section-title">Usuarios registrados</h3>
        <div class="flex gap-3">
          <input v-model="search" type="text" class="input w-48" placeholder="Buscar usuario..." />
          <select v-model="filterRole" class="input w-36">
            <option value="">Todos los roles</option>
            <option value="productor">Productor</option>
            <option value="comprador">Comprador</option>
            <option value="admin">Admin</option>
          </select>
        </div>
      </div>

      <div v-if="loading" class="flex justify-center py-16 text-gray-400">
        <div class="text-center"><div class="text-4xl mb-2">⚙️</div><div class="text-sm">Cargando...</div></div>
      </div>

      <div v-else-if="filteredUsers.length === 0" class="empty-state py-8">
        <div class="empty-icon">👥</div>
        <div class="empty-title">Sin usuarios que coincidan</div>
      </div>

      <div v-else class="table-wrapper">
        <table class="table">
          <thead>
            <tr>
              <th>Usuario</th>
              <th>Teléfono</th>
              <th>DNI</th>
              <th>Rol</th>
              <th>Registrado</th>
              <th>Cambiar rol</th>
              <th></th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="u in filteredUsers" :key="u.id">
              <td>
                <div class="flex items-center gap-3">
                  <div class="w-8 h-8 rounded-full bg-primary-100 flex items-center justify-center text-sm font-bold text-primary-700 flex-shrink-0">
                    {{ (u.nombre?.[0] ?? '?').toUpperCase() }}
                  </div>
                  <div>
                    <div class="font-medium text-gray-900 text-sm">{{ u.nombre }} {{ u.apellidos }}</div>
                    <div class="text-xs text-gray-400">{{ u.direccion || 'Sin dirección' }}</div>
                  </div>
                </div>
              </td>
              <td class="text-sm text-gray-600">{{ u.telefono || '-' }}</td>
              <td class="text-sm text-gray-600">{{ u.dni || '-' }}</td>
              <td><span :class="roleBadgeClass(u.role)">{{ roleLabel(u.role) }}</span></td>
              <td class="text-xs text-gray-400">{{ formatDate(u.created_at) }}</td>
              <td>
                <select
                  :value="u.role"
                  class="input py-1 text-xs w-28"
                  :disabled="saving === u.id"
                  @change="changeRole(u.id, ($event.target as HTMLSelectElement).value as UserRole)"
                >
                  <option value="productor">Productor</option>
                  <option value="comprador">Comprador</option>
                  <option value="admin">Admin</option>
                </select>
              </td>
              <td>
                <button class="btn-secondary btn-sm" @click="openEdit(u)">Editar</button>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- System info -->
    <div class="mt-6 grid grid-cols-1 lg:grid-cols-2 gap-4">
      <div class="card p-5">
        <h3 class="section-title mb-3">Información del sistema</h3>
        <div class="space-y-2 text-sm">
          <div class="flex justify-between py-2 border-b border-gray-50">
            <span class="text-gray-500">Plataforma</span>
            <span class="font-medium">BioHuertos Urbanos USAT 2026</span>
          </div>
          <div class="flex justify-between py-2 border-b border-gray-50">
            <span class="text-gray-500">Base de datos</span>
            <span class="font-medium text-primary-600">Supabase PostgreSQL</span>
          </div>
          <div class="flex justify-between py-2 border-b border-gray-50">
            <span class="text-gray-500">Frontend</span>
            <span class="font-medium">Vue 3 + Tailwind CSS</span>
          </div>
          <div class="flex justify-between py-2">
            <span class="text-gray-500">Total usuarios activos</span>
            <span class="font-bold text-gray-900">{{ stats.total }}</span>
          </div>
        </div>
      </div>

      <div class="card p-5">
        <h3 class="section-title mb-3">Distribución de roles</h3>
        <div class="space-y-3">
          <div v-for="item in [{ label: 'Productores', count: stats.productores, color: 'bg-primary-500' }, { label: 'Compradores', count: stats.compradores, color: 'bg-blue-400' }, { label: 'Admins', count: stats.admins, color: 'bg-red-400' }]" :key="item.label">
            <div class="flex justify-between text-sm text-gray-600 mb-1">
              <span>{{ item.label }}</span>
              <span class="font-medium">{{ item.count }}</span>
            </div>
            <div class="bg-gray-100 rounded-full h-2">
              <div
                class="h-2 rounded-full"
                :class="item.color"
                :style="{ width: stats.total > 0 ? (item.count / stats.total * 100) + '%' : '0%' }"
              ></div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit Modal -->
    <div v-if="showEditModal && editingUser" class="modal-overlay" @click.self="showEditModal = false">
      <div class="modal">
        <div class="modal-header">
          <h3 class="section-title">Editar usuario</h3>
          <button class="text-gray-400 hover:text-gray-600 text-xl" @click="showEditModal = false">✕</button>
        </div>
        <div class="modal-body space-y-4">
          <div class="form-grid">
            <div class="form-group">
              <label class="label">Nombre</label>
              <input v-model="editForm.nombre" type="text" class="input" />
            </div>
            <div class="form-group">
              <label class="label">Apellidos</label>
              <input v-model="editForm.apellidos" type="text" class="input" />
            </div>
          </div>
          <div class="form-group">
            <label class="label">Teléfono</label>
            <input v-model="editForm.telefono" type="tel" class="input" />
          </div>
          <div class="form-group">
            <label class="label">Rol</label>
            <select v-model="editForm.role" class="input">
              <option value="productor">Productor</option>
              <option value="comprador">Comprador</option>
              <option value="admin">Administrador</option>
            </select>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn-secondary" @click="showEditModal = false">Cancelar</button>
          <button class="btn-primary" :disabled="!!saving" @click="saveEdit">Guardar cambios</button>
        </div>
      </div>
    </div>
  </div>
</template>
