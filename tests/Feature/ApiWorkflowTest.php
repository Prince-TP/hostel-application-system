<?php

namespace Tests\Feature;

use App\Models\AccommodationApplication;
use App\Models\Hostel;
use App\Models\Room;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use PDOException;
use Tests\TestCase;

class ApiWorkflowTest extends TestCase
{
    use RefreshDatabase;

    public function test_api_health_check_reports_database_connectivity(): void
    {
        $this->getJson('/api/health')
            ->assertOk()
            ->assertExactJson(['ok' => true, 'database' => 'connected']);
    }

    public function test_api_health_check_returns_service_unavailable_when_database_fails(): void
    {
        DB::shouldReceive('select')
            ->once()
            ->with('SELECT 1')
            ->andThrow(new PDOException('Database connection failed.'));

        $this->getJson('/api/health')
            ->assertServiceUnavailable()
            ->assertExactJson(['ok' => false, 'database' => 'disconnected']);
    }

    public function test_student_registration_returns_a_sanctum_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'Alex Student',
            'email' => 'alex@example.test',
            'password' => 'A-secure-password-1',
            'password_confirmation' => 'A-secure-password-1',
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.role', 'student')
            ->assertJsonStructure(['data' => ['token', 'user' => ['id', 'email']]]);
        $this->assertDatabaseHas('users', ['email' => 'alex@example.test', 'role' => 'student']);
    }

    public function test_active_user_can_log_in_and_receive_a_sanctum_token(): void
    {
        User::create([
            'name' => 'Alex Student',
            'email' => 'alex@example.test',
            'password' => 'A-secure-password-1',
            'role' => 'student',
            'status' => 'active',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'alex@example.test',
            'password' => 'A-secure-password-1',
        ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'alex@example.test')
            ->assertJsonStructure(['data' => ['token']]);
        $this->assertNotEmpty($response->json('data.token'));
    }

    public function test_students_cannot_create_or_edit_hostels(): void
    {
        $student = User::create([
            'name' => 'Student',
            'email' => 'student@example.test',
            'password' => Hash::make('Password-12345'),
            'role' => 'student',
            'status' => 'active',
        ]);
        Sanctum::actingAs($student);

        $this->postJson('/api/v1/hostels', [
            'name' => 'Not allowed',
            'type' => 'mixed',
        ])->assertForbidden()->assertJsonPath('success', false);
    }

    public function test_admin_can_repeat_room_updates_and_complete_room_crud(): void
    {
        $admin = User::create([
            'name' => 'Admin',
            'email' => 'admin@example.test',
            'password' => Hash::make('Password-12345'),
            'role' => 'admin',
            'status' => 'active',
        ]);
        Sanctum::actingAs($admin);

        $hostel = $this->postJson('/api/v1/hostels', [
            'name' => 'Room CRUD Test Hall',
            'type' => 'mixed',
        ])->assertCreated()->json('data');
        $hostelId = $hostel['id'];
        $this->getJson("/api/v1/hostels/{$hostelId}")
            ->assertOk()
            ->assertJsonPath('data.id', $hostelId);

        $hostelUpdate = ['name' => 'Room CRUD Test Hall'];
        $this->patchJson("/api/v1/hostels/{$hostelId}", $hostelUpdate)
            ->assertOk()
            ->assertJsonPath('data.name', 'Room CRUD Test Hall');
        $this->patchJson("/api/v1/hostels/{$hostelId}", $hostelUpdate)
            ->assertOk()
            ->assertJsonPath('data.name', 'Room CRUD Test Hall');

        $room = $this->postJson('/api/v1/rooms', [
            'hostel_id' => $hostelId,
            'room_number' => 'CRUD-1',
            'type' => 'double',
            'capacity' => 2,
            'price_per_semester' => 58000,
            'status' => 'available',
        ])->assertCreated()->json('data');

        $roomId = $room['id'];
        $this->getJson("/api/v1/rooms/{$roomId}")
            ->assertOk()
            ->assertJsonPath('data.id', $roomId);

        $update = [
            'status' => 'maintenance',
            'price_per_semester' => 58000,
        ];
        $this->patchJson("/api/v1/rooms/{$roomId}", $update)
            ->assertOk()
            ->assertJsonPath('data.status', 'maintenance');
        $this->patchJson("/api/v1/rooms/{$roomId}", $update)
            ->assertOk()
            ->assertJsonPath('data.status', 'maintenance');

        $this->deleteJson("/api/v1/rooms/{$roomId}")
            ->assertOk()
            ->assertJsonPath('success', true);
        $this->getJson("/api/v1/rooms/{$roomId}")->assertNotFound();

        $this->deleteJson("/api/v1/hostels/{$hostelId}")
            ->assertOk()
            ->assertJsonPath('success', true);
        $this->getJson("/api/v1/hostels/{$hostelId}")->assertNotFound();
    }

    public function test_approving_an_application_creates_booking_and_updates_occupancy(): void
    {
        $admin = User::create([
            'name' => 'Admin',
            'email' => 'admin@example.test',
            'password' => Hash::make('Password-12345'),
            'role' => 'admin',
            'status' => 'active',
        ]);
        $student = User::create([
            'name' => 'Student',
            'email' => 'student@example.test',
            'password' => Hash::make('Password-12345'),
            'role' => 'student',
            'status' => 'active',
        ]);
        $hostel = Hostel::create(['name' => 'Test Hall', 'type' => 'mixed', 'status' => 'active']);
        $room = Room::create([
            'hostel_id' => $hostel->id,
            'room_number' => 'T-1',
            'type' => 'single',
            'capacity' => 1,
            'current_occupancy' => 0,
            'price_per_semester' => 25000,
            'status' => 'available',
        ]);
        $application = AccommodationApplication::create([
            'user_id' => $student->id,
            'hostel_id' => $hostel->id,
            'room_id' => $room->id,
            'academic_year' => '2026/2027',
            'semester' => '1',
            'status' => 'pending',
        ]);
        Sanctum::actingAs($admin);

        $this->patchJson("/api/v1/applications/{$application->id}/decision", ['status' => 'approved'])
            ->assertOk()
            ->assertJsonPath('data.status', 'approved');

        $this->assertDatabaseHas('bookings', [
            'application_id' => $application->id,
            'user_id' => $student->id,
            'room_id' => $room->id,
            'status' => 'confirmed',
        ]);
        $this->assertDatabaseHas('rooms', ['id' => $room->id, 'current_occupancy' => 1, 'status' => 'full']);
    }
}
