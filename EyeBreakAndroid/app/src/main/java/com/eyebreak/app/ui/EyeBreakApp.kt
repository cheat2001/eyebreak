package com.eyebreak.app.ui

import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.NavDestination.Companion.hierarchy
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.eyebreak.app.services.TimerViewModel
import com.eyebreak.app.ui.screens.*

enum class Screen(
    val route: String,
    val label: String,
    val selectedIcon: ImageVector,
    val unselectedIcon: ImageVector
) {
    Timer("timer", "General", Icons.Filled.Settings, Icons.Outlined.Settings),
    Breaks("breaks", "Breaks", Icons.Filled.Timer, Icons.Outlined.Timer),
    Reminders("reminders", "Remind", Icons.Filled.Notifications, Icons.Outlined.Notifications),
    Appearance("appearance", "Theme", Icons.Filled.Palette, Icons.Outlined.Palette),
    Stats("stats", "Stats", Icons.Filled.BarChart, Icons.Outlined.BarChart),
    About("about", "About", Icons.Filled.Info, Icons.Outlined.Info);
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EyeBreakApp(viewModel: TimerViewModel = viewModel()) {
    val navController = rememberNavController()
    val navBackStackEntry by navController.currentBackStackEntryAsState()
    val currentDestination = navBackStackEntry?.destination

    Scaffold(
        bottomBar = {
            NavigationBar {
                Screen.entries.forEach { screen ->
                    val selected = currentDestination?.hierarchy?.any { it.route == screen.route } == true
                    NavigationBarItem(
                        selected = selected,
                        onClick = {
                            navController.navigate(screen.route) {
                                popUpTo(navController.graph.findStartDestination().id) {
                                    saveState = true
                                }
                                launchSingleTop = true
                                restoreState = true
                            }
                        },
                        icon = {
                            Icon(
                                imageVector = if (selected) screen.selectedIcon else screen.unselectedIcon,
                                contentDescription = screen.label
                            )
                        },
                        label = { Text(screen.label) }
                    )
                }
            }
        }
    ) { padding ->
        NavHost(
            navController = navController,
            startDestination = Screen.Timer.route,
            modifier = Modifier.padding(padding)
        ) {
            composable(Screen.Timer.route) { TimerScreen(viewModel) }
            composable(Screen.Breaks.route) { BreakSettingsScreen(viewModel) }
            composable(Screen.Reminders.route) { RemindersScreen(viewModel) }
            composable(Screen.Appearance.route) { AppearanceScreen(viewModel) }
            composable(Screen.Stats.route) { StatsScreen(viewModel) }
            composable(Screen.About.route) { AboutScreen() }
        }
    }
}
