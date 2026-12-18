# godot/scripts/tablet

This folder contains the script files for various pages and components of the tablet interface in the KINETIC game. Each script extends the Godot `Control` node to provide specific functionalities such as displaying logs, handling user interactions, managing settings, and more.

- `log_row.gd`: A control node for displaying an entry with details like ID, title, author, date, and lock status.
- `page_main_menu.gd`: Manages the main menu page, including navigation, item selection, and self-test functionality.
- `page_messages.gd`: Handles the messages page, responsible for adding, clearing, and scrolling through messages.
- `page_placeholder.gd`: Provides a placeholder page template with basic refresh and action handling capabilities.
- `page_profile.gd`: Manages the profile page, building headers, stats grids, buttons, and handling actions.
- `page_settings.gd`: Manages the general settings page, including refreshing, handling actions, and resetting settings.
- `page_settings_audio.gd`: Manages the audio settings page, allowing users to adjust volume, mute options, and test tones.
- `page_settings_graphics.gd`: Manages the graphics settings page, enabling users to change resolution, anti-aliasing, and other visual options.
- `page_settings_hud.gd`: Manages the HUD colors settings page, allowing users to customize the appearance of the heads-up display.
