use crate::{app::App, command::InputMode, widgets::banner::BannerType};
use ratatui::{
    Frame,
    layout::{Constraint, Layout, Rect},
    style::{Color, Modifier, Style},
    widgets::{Block, BorderType, Paragraph},
};

pub fn draw(frame: &mut Frame, area: Rect, app: &App) {
    let [help_bar, banner_area] =
        Layout::horizontal([Constraint::Fill(1), Constraint::Fill(1)]).areas(area);

    if app.banner.is_visible() {
        let color = match app.banner.kind {
            BannerType::Success => Color::Green,
            BannerType::Error => Color::Red,
            BannerType::Info => Color::Blue,
        };

        let paragraph = Paragraph::new(app.banner.message.as_str())
            .style(Style::default().fg(color).add_modifier(Modifier::BOLD))
            .block(
                Block::bordered()
                    .border_type(BorderType::Rounded)
                    .border_style(Style::default().fg(Color::Yellow)),
            );

        frame.render_widget(paragraph, banner_area);
    }

    let help = match app.mode {
        InputMode::Normal => " ↑/↓ Navigate   •   Type Search   •   : Command Mode",
        InputMode::Command => {
            " ↑/↓ Navigate   •   Enter Execute   •   Tab Insert PID   •   Esc Cancel   •   ⌫ Delete   •   q Exit "
        }
    };

    let footer = Paragraph::new(help)
        .style(
            Style::default()
                .fg(Color::Gray)
                .add_modifier(Modifier::BOLD),
        )
        .block(
            Block::bordered()
                .title(" Help ")
                .title_style(
                    Style::default()
                        .fg(Color::Yellow)
                        .add_modifier(Modifier::BOLD),
                )
                .border_type(BorderType::Rounded)
                .border_style(Style::default().fg(Color::Yellow)),
        );

    frame.render_widget(footer, help_bar);
}
