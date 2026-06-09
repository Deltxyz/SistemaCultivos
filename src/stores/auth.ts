import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import type { User, Session } from '@supabase/supabase-js'
import { supabase } from '../lib/supabase'
import type { Profile, UserRole } from '../lib/types'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)
  const profile = ref<Profile | null>(null)
  const session = ref<Session | null>(null)
  const loading = ref(true)

  const isAuthenticated = computed(() => !!user.value)
  const role = computed<UserRole | null>(() => profile.value?.role ?? null)
  const isProductor = computed(() => profile.value?.role === 'productor')
  const isComprador = computed(() => profile.value?.role === 'comprador')
  const isAdmin = computed(() => profile.value?.role === 'admin')
  const fullName = computed(() => {
    if (!profile.value) return ''
    return `${profile.value.nombre} ${profile.value.apellidos}`.trim()
  })

  async function loadProfile(userId: string) {
    const { data, error } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', userId)
      .maybeSingle()
    if (!error && data) {
      profile.value = data as Profile
    }
  }

  async function init() {
    loading.value = true
    const { data: { session: s } } = await supabase.auth.getSession()
    session.value = s
    user.value = s?.user ?? null
    if (user.value) {
      await loadProfile(user.value.id)
    }
    loading.value = false

    supabase.auth.onAuthStateChange((_event, s) => {
      (async () => {
        session.value = s
        user.value = s?.user ?? null
        if (user.value) {
          await loadProfile(user.value.id)
        } else {
          profile.value = null
        }
      })()
    })
  }

  async function signIn(email: string, password: string) {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password })
    if (error) throw error
    user.value = data.user
    session.value = data.session
    if (data.user) await loadProfile(data.user.id)
    return data
  }

  async function signUp(
    email: string,
    password: string,
    metadata: { nombre: string; apellidos: string; telefono: string; role: UserRole }
  ) {
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options: { data: metadata }
    })
    if (error) throw error
    if (data.user) {
      const { error: profileError } = await supabase.from('profiles').upsert({
        id: data.user.id,
        nombre: metadata.nombre,
        apellidos: metadata.apellidos,
        telefono: metadata.telefono,
        role: metadata.role,
      })
      if (!profileError) await loadProfile(data.user.id)
    }
    return data
  }

  async function signOut() {
    await supabase.auth.signOut()
    user.value = null
    profile.value = null
    session.value = null
  }

  async function updateProfile(updates: Partial<Profile>) {
    if (!user.value) return
    const { data, error } = await supabase
      .from('profiles')
      .update({ ...updates, updated_at: new Date().toISOString() })
      .eq('id', user.value.id)
      .select()
      .single()
    if (error) throw error
    profile.value = data as Profile
  }

  return {
    user, profile, session, loading,
    isAuthenticated, role, isProductor, isComprador, isAdmin, fullName,
    init, signIn, signUp, signOut, updateProfile, loadProfile
  }
})
