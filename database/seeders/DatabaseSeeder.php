<?php

namespace Database\Seeders;

use App\Models\Hostel;
use App\Models\Room;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $hostels = [
            ['name' => 'Kenyatta Residence', 'type' => 'male', 'location' => 'East campus', 'description' => 'A calm, secure residence close to the library.', 'warden_name' => 'James Kipchoge', 'total_capacity' => 80, 'amenities' => ['Wi-Fi', 'Study lounge', 'Laundry']],
            ['name' => 'Jomo Residence', 'type' => 'female', 'location' => 'North campus', 'description' => 'A welcoming residence with 24-hour support.', 'warden_name' => 'Faith Muthoni', 'total_capacity' => 72, 'amenities' => ['Wi-Fi', 'Common room', 'Security']],
            ['name' => 'United Hall', 'type' => 'mixed', 'location' => 'South campus', 'description' => 'Comfortable accommodation with shared facilities.', 'warden_name' => 'Peter Omondi', 'total_capacity' => 96, 'amenities' => ['Wi-Fi', 'Kitchen', 'Study room']],
        ];

        foreach ($hostels as $data) {
            $hostel = Hostel::firstOrCreate(['name' => $data['name']], $data);
            foreach ([['room_number' => '101', 'type' => 'single', 'capacity' => 1, 'price_per_semester' => 70000], ['room_number' => '102', 'type' => 'double', 'capacity' => 2, 'price_per_semester' => 56000]] as $room) {
                Room::firstOrCreate(
                    ['hostel_id' => $hostel->id, 'room_number' => $room['room_number']],
                    $room + ['hostel_id' => $hostel->id, 'floor' => '1', 'status' => 'available', 'amenities' => ['Wi-Fi', 'Desk']]
                );
            }
        }
    }
}
