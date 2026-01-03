import { Routes, Route, Navigate } from "react-router-dom";
import RequireAuth from "./features/auth/RequireAuth";
import Login from "./features/auth/Login";
import UsersPage from "./features/users/UserPage";
import RolesPage from "./features/roles/RolesPage";
import PostPage from "./features/posts/PostPage";
import EventsPage from "./features/events/EventsPage";
import Land from "./features/auth/land"; // 👈 Landing page
import CreateEventPage from "./features/events/CreateEventPage";
import ParticipantManagementPage from "./features/events/ParticipantManagementPage";
import PendingEventsPage from "./features/events/PendingEventPage";
import AdminLayout from "./layouts/AdminLayout";

export default function App() {
  return (
    <Routes>
      {/* 🌍 Public routes */}
      <Route path="/" element={<Land />} /> {/* ✅ Landing page is default */}
      <Route path="/login" element={<Login />} />

      {/* 🔒 Protected routes */}
      <Route element={<RequireAuth />}>
        <Route element={<AdminLayout />}>
          <Route path="/users" element={<UsersPage />} />
          <Route path="/roles" element={<RolesPage />} />
          <Route path="/post" element={<PostPage />} />
          <Route path="/events" element={<EventsPage />} />
          <Route path="/events/create" element={<CreateEventPage />} />
          <Route path="/events/participants" element={<ParticipantManagementPage />} />
          <Route path="/events/pending" element={<PendingEventsPage />} />
          {/* 🧭 Catch-all redirect */}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Route>
    </Routes>
  );
}
