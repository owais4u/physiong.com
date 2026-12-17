"use client";

import { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import type { Appointment, DemoStore, Encounter, Patient } from "@/lib/demo-types";
import { bookDemoAppointment, recordDemoEncounter, registerDemoPatient } from "@/lib/demo-workflows.mjs";
import { isApiPortalMode, isLocalDemoMode } from "@/lib/portal-mode";

const STORAGE_KEY = "physiong.clinic-demo.v1";
type ApiRow = Record<string, unknown>;
type AddPatientInput = Pick<Patient, "name" | "phone" | "email">;
type BookInput = Pick<Appointment, "patientName" | "phone" | "service" | "date" | "time">;
type AddEncounterInput = Omit<Encounter, "id" | "createdAt" | "patientName"> & { patientId: string };
type BookingResult = { ok: boolean; appointment?: Appointment; message?: string };

function dateKey(offsetDays = 0) {
  const partsToday = new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Kolkata", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(new Date());
  const today = Object.fromEntries(partsToday.map((part) => [part.type, part.value]));
  const date = new Date(Date.UTC(Number(today.year), Number(today.month) - 1, Number(today.day) + offsetDays, 12));
  const parts = new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Kolkata", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(date);
  const values = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  return `${values.year}-${values.month}-${values.day}`;
}

function createSeed(): DemoStore {
  const today = dateKey();
  const tomorrow = dateKey(1);
  const createdAt = new Date().toISOString();
  const patients: Patient[] = [
    { id: "demo-patient-1", name: "Ananya Sharma", phone: "+91 98••• 4102", createdAt, status: "Active" },
    { id: "demo-patient-2", name: "Kabir Mehra", phone: "+91 98••• 7314", createdAt, status: "Active" },
    { id: "demo-patient-3", name: "Sara Khan", phone: "+91 98••• 2865", createdAt, status: "Active" },
  ];
  return {
    patients,
    appointments: [
      { id: "demo-appointment-1", patientId: patients[0].id, patientName: patients[0].name, phone: patients[0].phone, service: "Initial assessment", date: today, time: "09:30", durationMinutes: 45, status: "Checked in", createdAt },
      { id: "demo-appointment-2", patientId: patients[1].id, patientName: patients[1].name, phone: patients[1].phone, service: "Manual therapy", date: today, time: "11:00", durationMinutes: 45, status: "Scheduled", createdAt },
      { id: "demo-appointment-3", patientId: patients[2].id, patientName: patients[2].name, phone: patients[2].phone, service: "Rehabilitation session", date: today, time: "14:00", durationMinutes: 45, status: "Scheduled", createdAt },
      { id: "demo-appointment-4", patientId: patients[0].id, patientName: patients[0].name, phone: patients[0].phone, service: "Follow-up", date: tomorrow, time: "10:00", durationMinutes: 45, status: "Scheduled", createdAt },
    ],
    encounters: [
      { id: "demo-encounter-1", patientName: patients[0].name, date: today, presentingConcern: "Demo record — no clinical details", assessment: "Sample assessment for interface preview", treatment: "Sample treatment entry", plan: "Sample follow-up plan", createdAt },
    ],
  };
}

type DemoContextValue = DemoStore & {
  ready: boolean;
  error: string;
  addPatient: (input: AddPatientInput) => Promise<{ patient: Patient; created: boolean }>;
  bookAppointment: (input: BookInput) => Promise<BookingResult>;
  addEncounter: (input: AddEncounterInput) => Promise<{ ok: boolean; message?: string; encounter?: Encounter }>;
  updateAppointmentStatus: (id: string, status: Appointment["status"]) => Promise<void>;
  resetDemo: () => void;
};

const DemoContext = createContext<DemoContextValue | null>(null);

export function DemoDataProvider({ children }: Readonly<{ children: React.ReactNode }>) {
  const [store, setStore] = useState<DemoStore>({ patients: [], appointments: [], encounters: [] });
  const [ready, setReady] = useState(false);
  const [error, setError] = useState("");

  useEffect(() => {
    if (isApiPortalMode && !isLocalDemoMode) {
      Promise.all([apiRequest<ApiRow[]>("patients"), apiRequest<ApiRow[]>("appointments"), apiRequest<ApiRow[]>("encounters")])
        .then(([patients, appointments, encounters]) => setStore({ patients: patients.map(toPatient), appointments: appointments.map(toAppointment), encounters: encounters.map(toEncounter) }))
        .catch((cause: unknown) => setError(cause instanceof Error ? cause.message : "Clinic records could not be loaded."))
        .finally(() => setReady(true));
      return;
    }

    let next: DemoStore | undefined;
    if (isLocalDemoMode) {
      try {
        const raw = window.localStorage.getItem(STORAGE_KEY);
        if (raw) {
          const parsed = JSON.parse(raw) as DemoStore;
          if (Array.isArray(parsed.patients) && Array.isArray(parsed.appointments) && Array.isArray(parsed.encounters)) next = parsed;
        }
      } catch {
        try { window.localStorage.removeItem(STORAGE_KEY); } catch { /* Browser storage may be unavailable. */ }
      }
    }
    // Client storage is read after hydration to keep the initial render consistent.
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setStore(next ?? (isLocalDemoMode ? createSeed() : { patients: [], appointments: [], encounters: [] }));
    setReady(true);
  }, []);

  useEffect(() => {
    if (ready && isLocalDemoMode) {
      try { window.localStorage.setItem(STORAGE_KEY, JSON.stringify(store)); } catch { /* Optional demo persistence. */ }
    }
  }, [ready, store]);

  const addPatient = useCallback(async (input: AddPatientInput) => {
    setError("");
    if (isApiPortalMode && !isLocalDemoMode) {
      const row = await apiRequest<ApiRow>("patients", { method: "POST", body: JSON.stringify({ displayName: input.name, phone: input.phone, email: input.email, consentType: "treatment", consentVersion: "patient-registration-v1" }) });
      const patient = toPatient(row);
      setStore((current) => ({ ...current, patients: [patient, ...current.patients] }));
      return { patient, created: true };
    }
    const result = registerDemoPatient(store, input);
    if (result.created) setStore(result.store as DemoStore);
    return { patient: result.patient as Patient, created: result.created };
  }, [store]);

  const bookAppointment = useCallback(async (input: BookInput): Promise<BookingResult> => {
    setError("");
    if (isApiPortalMode && !isLocalDemoMode) {
      try {
        const row = await apiRequest<ApiRow>("appointments/bookings", {
          method: "POST",
          body: JSON.stringify({ displayName: input.patientName, phone: input.phone, service: input.service, startsAt: new Date(`${input.date}T${input.time}:00+05:30`).toISOString(), durationMinutes: 45, consentVersion: "contact-for-booking-v1" }),
        });
        const appointment = toAppointment({ ...row, patient_name: input.patientName, phone: input.phone });
        const hasPatient = store.patients.some((patient) => patient.phone.replace(/\D/g, "") === input.phone.replace(/\D/g, ""));
        setStore((current) => ({
          ...current,
          patients: hasPatient || !appointment.patientId ? current.patients : [{ id: appointment.patientId, name: input.patientName, phone: input.phone, createdAt: new Date().toISOString(), status: "Active" }, ...current.patients],
          appointments: [appointment, ...current.appointments],
        }));
        return { ok: true, appointment };
      } catch (cause) {
        const message = cause instanceof Error ? cause.message : "The appointment could not be saved.";
        setError(message);
        return { ok: false, message };
      }
    }
    const result = bookDemoAppointment(store, input);
    if (!result.ok) return result;
    setStore(result.store as DemoStore);
    return { ok: true, appointment: result.appointment as Appointment };
  }, [store]);

  const addEncounter = useCallback(async (input: AddEncounterInput) => {
    setError("");
    if (isApiPortalMode && !isLocalDemoMode) {
      try {
        const row = await apiRequest<ApiRow>("encounters", { method: "POST", body: JSON.stringify({ patientId: input.patientId, appointmentId: input.appointmentId, presentingConcern: input.presentingConcern, assessment: input.assessment, treatment: input.treatment, plan: input.plan }) });
        const patientName = store.patients.find((patient) => patient.id === input.patientId)?.name ?? "Patient";
        const encounter = toEncounter({ ...row, patient_name: patientName });
        setStore((current) => ({ ...current, encounters: [encounter, ...current.encounters] }));
        return { ok: true, encounter };
      } catch (cause) {
        const message = cause instanceof Error ? cause.message : "The clinical note could not be saved.";
        setError(message);
        return { ok: false, message };
      }
    }
    const result = recordDemoEncounter(store, input);
    if (!result.ok) return result;
    setStore(result.store as DemoStore);
    return { ok: true, encounter: result.encounter as Encounter };
  }, [store]);

  const updateAppointmentStatus = useCallback(async (id: string, status: Appointment["status"]) => {
    setError("");
    if (isApiPortalMode && !isLocalDemoMode) {
      const dbStatus = ({ Scheduled: "scheduled", "Checked in": "checked_in", Completed: "completed", Cancelled: "cancelled", "No-show": "no_show" } as const)[status];
      try {
        await apiRequest<ApiRow>(`appointments/${encodeURIComponent(id)}/status`, { method: "PATCH", body: JSON.stringify({ status: dbStatus }) });
      } catch (cause) {
        setError(cause instanceof Error ? cause.message : "Appointment status could not be saved.");
        return;
      }
    }
    setStore((current) => ({ ...current, appointments: current.appointments.map((appointment) => appointment.id === id ? { ...appointment, status } : appointment) }));
  }, []);

  const resetDemo = useCallback(() => {
    if (!isLocalDemoMode) return;
    const next = createSeed();
    setStore(next);
    try { window.localStorage.setItem(STORAGE_KEY, JSON.stringify(next)); } catch { /* Current session still resets. */ }
  }, []);

  const value = useMemo(() => ({ ...store, ready, error, addPatient, bookAppointment, addEncounter, updateAppointmentStatus, resetDemo }), [store, ready, error, addPatient, bookAppointment, addEncounter, updateAppointmentStatus, resetDemo]);
  return <DemoContext.Provider value={value}>{children}</DemoContext.Provider>;
}

async function apiRequest<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(`/api/portal/${path}`, { ...init, headers: { "Content-Type": "application/json", ...init?.headers }, cache: "no-store" });
  const payload = await response.json().catch(() => ({})) as { data?: T; error?: string; message?: string | string[] };
  if (!response.ok) {
    const message = Array.isArray(payload.message) ? payload.message[0] : payload.message;
    throw new Error(payload.error ?? message ?? "The request could not be completed.");
  }
  return (payload.data ?? payload) as T;
}

function toPatient(row: ApiRow): Patient {
  return { id: String(row.id), name: String(row.display_name ?? row.name ?? ""), phone: String(row.phone ?? ""), email: typeof row.email === "string" ? row.email : undefined, createdAt: new Date(String(row.created_at ?? new Date().toISOString())).toISOString(), status: row.status === "inactive" ? "Inactive" : "Active" };
}

function toAppointment(row: ApiRow): Appointment {
  const startsAt = new Date(String(row.starts_at));
  const parts = new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Kolkata", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(startsAt);
  const part = (key: string) => parts.find((item) => item.type === key)?.value ?? "";
  const dbStatus = String(row.status ?? "scheduled");
  const status = ({ scheduled: "Scheduled", checked_in: "Checked in", completed: "Completed", cancelled: "Cancelled", no_show: "No-show" } as Record<string, Appointment["status"]>)[dbStatus] ?? "Scheduled";
  return { id: String(row.id), patientId: String(row.patient_id), patientName: String(row.patient_name ?? "Patient"), phone: String(row.phone ?? ""), service: String(row.service ?? ""), date: `${part("year")}-${part("month")}-${part("day")}`, time: new Intl.DateTimeFormat("en-GB", { timeZone: "Asia/Kolkata", hour: "2-digit", minute: "2-digit", hourCycle: "h23" }).format(startsAt), durationMinutes: Number(row.duration_minutes ?? 45), status, createdAt: new Date(String(row.created_at ?? new Date().toISOString())).toISOString() };
}

function toEncounter(row: ApiRow): Encounter {
  const createdAt = new Date(String(row.created_at ?? new Date().toISOString())).toISOString();
  return { id: String(row.id), patientId: String(row.patient_id), appointmentId: typeof row.appointment_id === "string" ? row.appointment_id : undefined, patientName: String(row.patient_name ?? "Patient"), date: new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Kolkata", year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date(createdAt)), presentingConcern: String(row.presenting_concern ?? ""), assessment: String(row.assessment ?? ""), treatment: String(row.treatment ?? ""), plan: String(row.plan ?? ""), createdAt };
}

export function useDemoData() {
  const context = useContext(DemoContext);
  if (!context) throw new Error("useDemoData must be used inside DemoDataProvider");
  return context;
}

export { dateKey };
